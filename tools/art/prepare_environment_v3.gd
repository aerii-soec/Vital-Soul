extends "res://tools/art/prepare_environment_v2.gd"
## Offline v3 resolution profiles; reuses the established source/crop/palette pipeline.
const OUTPUT := "res://art/environment/props/v3/"
const RESIDENTS := "res://art/characters/monsters/generic_residents/v3/"
func _prepare() -> void:
 if "--residents-only" in OS.get_cmdline_user_args():
  DirAccess.make_dir_recursive_absolute(RESIDENTS)
  _prepare_residents(Image.load_from_file(SOURCE + "utility_and_residents.png"))
  print("Adult resident exports prepared; child player and all other artwork unchanged.")
  quit()
  return
 DirAccess.make_dir_recursive_absolute(OUTPUT)
 DirAccess.make_dir_recursive_absolute(RESIDENTS)
 var manifest = JSON.parse_string(FileAccess.get_file_as_string("res://tools/art/environment_scale_manifest.json"))
 var sizes: Dictionary = {}
 for record in manifest.props: sizes[record.name] = Vector2i(int(record.size[0]), int(record.size[1]))
 var sheets: Array[Image] = [Image.load_from_file(SOURCE + "ruins_and_settlement.png"), Image.load_from_file(SOURCE + "utility_and_residents.png")]
 for record in PROPS:
  var name := String(record[0])
  var cell := _cell(sheets[int(record[1])], 4, 4, int(record[2]))
  _crisp(cell)
  var image := cell.get_region(cell.get_used_rect())
  var size: Vector2i = sizes[name]
  if name in ["house", "workshop"]:
   # Preserve roof and facade design, allot more logical pixels to the entrance storey.
   var split := roundi(image.get_height() * 0.70)
   var roof := image.get_region(Rect2i(0, 0, image.get_width(), split))
   var frontage := image.get_region(Rect2i(0, split, image.get_width(), image.get_height() - split))
   roof.resize(size.x, 36, Image.INTERPOLATE_NEAREST)
   frontage.resize(size.x, size.y - 36, Image.INTERPOLATE_NEAREST)
   image = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
   image.blit_rect(roof, Rect2i(Vector2i.ZERO, roof.get_size()), Vector2i.ZERO)
   image.blit_rect(frontage, Rect2i(Vector2i.ZERO, frontage.get_size()), Vector2i(0, 36))
  else:
   image.resize(size.x, size.y, Image.INTERPOLATE_NEAREST)
  _crisp(image, 0.03, 0.08)
  _write(OUTPUT + name + ".png", image)
  _frames(name, OUTPUT)
 # Registered lamp states retain identical crop, dimensions and foot location.
 var bounds := Rect2i()
 var cells: Array[Image] = []
 for index in range(8, 11):
  var cell := _cell(sheets[1], 4, 4, index)
  _crisp(cell)
  bounds = cell.get_used_rect() if index == 8 else bounds.merge(cell.get_used_rect())
  cells.append(cell)
 for index in range(3):
  var name: String = ["lamp", "lamp_weak", "lamp_active"][index]
  var image := cells[index].get_region(bounds)
  image.resize(20, 68, Image.INTERPOLATE_NEAREST)
  _crisp(image, 0.03, 0.08)
  _write(OUTPUT + name + ".png", image)
  _frames(name, OUTPUT)
  if index == 2:
   for y in image.get_height():
    for x in image.get_width():
     var color := image.get_pixel(x, y)
     if color.a > 0 and color.g > color.r * 1.12 and color.b > color.r * 1.12:
      image.set_pixel(x,y,Color(maxf(color.g,color.b),color.g * 0.88,color.r * 0.7,color.a))
   _crisp(image)
   _write(OUTPUT + "lamp_warm.png",image)
   _frames("lamp_warm",OUTPUT)
 for name in ["wall_pier", "distant_house", "stone_stack"]:
  var original: String = {"wall_pier":"ruin_column", "distant_house":"house", "stone_stack":"broken_column"}[name]
  var source: Array
  for record in PROPS:
   if String(record[0]) == original: source = record
  var cell := _cell(sheets[int(source[1])],4,4,int(source[2]))
  _crisp(cell)
  var image := cell.get_region(cell.get_used_rect())
  var size: Vector2i = sizes[name]
  image.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
  _crisp(image,0.03,0.08)
  _write(OUTPUT+name+".png",image)
  _frames(name,OUTPUT)
 _prepare_residents(sheets[1])
 var lamp_frames := FileAccess.get_file_as_string(PROP_DIR + "pulse_lamp_frames.tres")
 FileAccess.open(OUTPUT + "pulse_lamp_frames.tres", FileAccess.WRITE).store_string(lamp_frames.replace(PROP_DIR, OUTPUT))
 print("V3 scale exports prepared from unchanged source art.")
 quit()


func _prepare_residents(sheet: Image) -> void:
 for index in range(3):
  var cell := _cell(sheet,4,4,index+12)
  _crisp(cell)
  var image := cell.get_region(cell.get_used_rect())
  var height: int = [54,58,62][index]
  image.resize(roundi(float(image.get_width()) * height / image.get_height()),height,Image.INTERPOLATE_NEAREST)
  _crisp(image,0.02,0.05)
  var canvas := Image.create(56,64,false,Image.FORMAT_RGBA8)
  canvas.fill(Color.TRANSPARENT)
  canvas.blit_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),Vector2i(int((56-image.get_width())/2),64-height))
  var name: String = ["apron","worker","courier"][index]
  _write(RESIDENTS+name+".png",canvas)
  _frames(name,RESIDENTS)
