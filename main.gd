extends Control
const GENRES = ["Drama","Horror","Comedy","Action","Thriller","Sci-fi","Romance"]
const ROLES = ["Director","Actor","Actor","Cinematographer","Editor","Composer","Writer"]
const SLOTS = ["Director","Lead","Supporting","Camera","Editor","Composer","Writer"]
const STUDIOS = [
 ["Universal Pictures",85,68,85], ["Warner Bros. Pictures",88,58,87],
 ["Paramount Pictures",78,52,80], ["Sony Pictures",80,65,81],
 ["Walt Disney Studios",96,40,90], ["Lionsgate",68,72,76],
 ["A24",52,91,76], ["Neon",45,95,74], ["Focus Features",55,85,79],
 ["Searchlight Pictures",60,86,83], ["Amazon MGM Studios",85,65,74],
 ["Netflix",95,58,80]]
var rng = RandomNumberGenerator.new()
var money = 2500000.0
var rep = 15
var week = 1
var market = []
var talent = []
var project = {}
var offers = []
var history = []
var cast = {}
var screen = "Scripts"
var slot = 0
var search = ""
var page = 0
const PAGE_SIZE = 12
var sort_key = "fame"
var sort_desc = true
var offer_index = 0
var toolbar: VBoxContainer
var scroller: ScrollContainer
var root: VBoxContainer
var body: VBoxContainer
var status: Label
var portrait: TextureRect
var attribution: Label
var photo_http: HTTPRequest
var photo_meta: HTTPRequest
var portrait_id = ""
var report = ""
func _ready():
 rng.randomize()
 load_talent()
 if not load_game():
  generate_market()
 if project.has("deal"): screen="Production"
 elif not project.is_empty(): screen="Package"
 draw_ui()
func load_talent():
 if FileAccess.file_exists("res://data/talent.json"):
  var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/talent.json"))
  if parsed is Array: talent = parsed
 if talent.is_empty():
  var seeds = {"Director":["Christopher Nolan","Greta Gerwig","Bong Joon-ho","Denis Villeneuve","Jordan Peele"],"Actor":["Cillian Murphy","Florence Pugh","Denzel Washington","Margot Robbie","Paul Mescal","Saoirse Ronan","Michelle Yeoh","Willem Dafoe","Zendaya","Oscar Isaac"],"Cinematographer":["Roger Deakins","Hoyte van Hoytema","Rachel Morrison"],"Editor":["Thelma Schoonmaker","Jennifer Lame","Joe Walker"],"Composer":["Hans Zimmer","Ludwig Göransson","Hildur Guðnadóttir"],"Writer":["Charlie Kaufman","Celine Song","Tony Kushner"]}
  for role in seeds:
   for n in seeds[role]:
    talent.append({"id":n,"name":n,"roles":[role],"fame":rng.randi_range(50,90),"skill":rng.randi_range(70,98),"photo":""})
func cash(v):
 return "$%.2fM" % (float(v)/1000000.0)
func generate_market():
 market.clear()
 var a = ["The Last","Silent","Broken","Midnight","Beyond","The Other","Invisible","Cold"]
 var b = ["Signal","Witness","Harbor","Empire","Garden","Season","Promise","Hour"]
 for i in range(10):
  var g = rng.randi_range(0,GENRES.size()-1)
  var q = rng.randi_range(40,95)
  market.append({"title":a.pick_random()+" "+b.pick_random(),"genre":GENRES[g],"quality":q,"appeal":rng.randi_range(30,95),"price":rng.randi_range(20000,130000),"base":rng.randi_range(400000,1800000)})
func save_game():
 var f = FileAccess.open("user://career.json",FileAccess.WRITE)
 if f: f.store_string(JSON.stringify({"money":money,"rep":rep,"week":week,"market":market,"project":project,"offers":offers,"history":history,"cast":cast,"report":report}))
func load_game():
 if not FileAccess.file_exists("user://career.json"): return false
 var d = JSON.parse_string(FileAccess.get_file_as_string("user://career.json"))
 if not d is Dictionary: return false
 money=d.money
 rep=int(d.rep)
 week=int(d.week)
 market=d.market
 project=d.project
 offers=d.offers
 history=d.history
 cast=d.cast
 report=d.get("report","")
 return true
func go(s):
 screen=s
 page=0
 search=""
 offer_index=0
 save_game()
 draw_ui()
func label(parent,t,sz=22):
 var l=Label.new()
 l.text=t
 l.add_theme_font_size_override("font_size",sz)
 l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 parent.add_child(l)
 return l
func btn(parent,t,fn):
 var b=Button.new()
 b.text=t
 b.custom_minimum_size=Vector2(0,54)
 b.mouse_filter=Control.MOUSE_FILTER_PASS
 b.action_mode=BaseButton.ACTION_MODE_BUTTON_RELEASE
 b.add_theme_font_size_override("font_size",20)
 b.pressed.connect(fn)
 parent.add_child(b)
 return b
func draw_ui():
 for c in get_children():
  remove_child(c)
  c.queue_free()
 var bg=ColorRect.new()
 bg.color=Color("#101722")
 bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(bg)
 root=VBoxContainer.new()
 root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 root.offset_left=24
 root.offset_right=-24
 root.offset_top=14
 root.offset_bottom=-14
 root.add_theme_constant_override("separation",10)
 add_child(root)
 label(root,"ABOVE THE LINE  /  INDEPENDENT PRODUCER",29)
 status=label(root,"Week %d   |   Capital %s   |   Reputation %d   |   Talent %s" % [week,cash(money),rep,str(talent.size())],22)
 var nav=HBoxContainer.new()
 root.add_child(nav)
 for s in ["Scripts","Package","Talent","Studios","Production","Filmography"]:
  btn(nav,s,go.bind(s)).size_flags_horizontal=Control.SIZE_EXPAND_FILL
 toolbar=VBoxContainer.new()
 root.add_child(toolbar)
 var sc=ScrollContainer.new()
 scroller=sc
 sc.scroll_deadzone=16
 sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 sc.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
 sc.size_flags_vertical=Control.SIZE_EXPAND_FILL
 root.add_child(sc)
 var bar=sc.get_v_scroll_bar()
 bar.custom_minimum_size.x=24
 body=VBoxContainer.new()
 body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 body.mouse_filter=Control.MOUSE_FILTER_PASS
 body.add_theme_constant_override("separation",8)
 sc.add_child(body)
 match screen:
  "Scripts": scripts()
  "Package": package()
  "Talent": roster()
  "Studios": studios()
  "Production": production()
  "Filmography": filmography()
func scripts():
 label(body,"SCREENPLAY MARKET",26)
 if not project.is_empty():
  label(body,"You already own "+project.title+". Finish or abandon it before acquiring another screenplay.")
  return
 btn(body,"Refresh market (+1 week)",func():
  week+=1
  generate_market()
  go("Scripts"))
 btn(body,"Develop an original screenplay ($80,000 / 8 weeks)",func(): 
  if money>=80000:
   money-=80000
   week+=8
   project={"title":"Original Feature "+str(week),"genre":GENRES.pick_random(),"quality":rng.randi_range(48,96),"appeal":rng.randi_range(35,90),"base":800000,"price":80000}
   go("Package"))
 for p in market:
  btn(body,"%s  |  %s  |  Script %d  |  Appeal %d  |  Rights %s" % [p.title,p.genre,p.quality,p.appeal,cash(p.price)],func():
   if money>=p.price:
    money-=p.price
    project=p.duplicate(true)
    go("Package"))
func fee(p):
 return 12000.0+pow(float(p.fame)/100.0,4)*1100000.0
func budget():
 var total=float(project.get("base",0))
 for p in cast.values(): total+=fee(p)
 return total
func package():
 if project.is_empty(): label(body,"Acquire a screenplay first."); return
 label(body,project.title+"  /  "+project.genre,29)
 label(body,"Script %d   |   Audience appeal %d   |   Estimated production %s" % [project.quality,project.appeal,cash(budget())])
 if project.has("deal"):
  label(body,"Package locked under studio contract.")
  return
 var title_edit=LineEdit.new()
 title_edit.text=project.title
 title_edit.text_submitted.connect(func(t):
  project.title=t
  save_game())
 body.add_child(title_edit)
 for i in range(SLOTS.size()):
  var key=SLOTS[i]
  var n=cast.get(key,{}).get("name","Unattached")
  btn(body,key+"  /  "+n,func():
   slot=i
   go("Talent"))
 btn(body,"Pitch package",func(): go("Studios"))
 btn(body,"Abandon project (rights sunk)",func():
  project={}
  cast={}
  offers=[]
  go("Scripts"))
func filtered_talent():
 var matches=[]
 var needle=search.strip_edges().to_lower()
 for p in talent:
  if ROLES[slot] in p.roles and (needle.is_empty() or needle in p.name.to_lower()):
   matches.append(p)
 matches.sort_custom(func(a,b):
  var av=a.name.to_lower() if sort_key=="name" else (fee(a) if sort_key=="fee" else float(a.get(sort_key,0)))
  var bv=b.name.to_lower() if sort_key=="name" else (fee(b) if sort_key=="fee" else float(b.get(sort_key,0)))
  if av==bv: return a.name.naturalnocasecmp_to(b.name)<0
  return av>bv if sort_desc else av<bv)
 return matches
func choose_sort(key):
 if sort_key==key:
  sort_desc=not sort_desc
 else:
  sort_key=key
  sort_desc=key!="name" and key!="fee"
 page=0
 draw_ui()
func roster():
 if project.is_empty() or project.has("deal"):
  label(body,"Acquire an unsigned project to attach talent.")
  return
 var filters=HBoxContainer.new()
 toolbar.add_child(filters)
 var roles=OptionButton.new()
 roles.custom_minimum_size=Vector2(190,54)
 for item in SLOTS: roles.add_item(item)
 roles.select(slot)
 roles.item_selected.connect(func(i):
  slot=i
  page=0
  draw_ui())
 filters.add_child(roles)
 var input=LineEdit.new()
 input.placeholder_text="Search by name"
 input.text=search
 input.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 filters.add_child(input)
 var search_button=btn(filters,"Search",func():
  search=input.text
  page=0
  draw_ui())
 input.text_submitted.connect(func(t):
  search=t
  page=0
  draw_ui())
 btn(filters,"Clear",func():
  search=""
  page=0
  draw_ui())
 var matches=filtered_talent()
 var pages=max(1,ceili(float(matches.size())/PAGE_SIZE))
 page=clampi(page,0,pages-1)
 var controls=HBoxContainer.new()
 toolbar.add_child(controls)
 btn(controls,"First",func(): set_talent_page(0)).disabled=page==0
 btn(controls,"Previous",func(): set_talent_page(page-1)).disabled=page==0
 var count=label(controls,"%s  |  %d / %d  |  %d people" % [SLOTS[slot],page+1,pages,matches.size()],19)
 count.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 count.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 btn(controls,"Next",func(): set_talent_page(page+1)).disabled=page>=pages-1
 btn(controls,"Last",func(): set_talent_page(pages-1)).disabled=page>=pages-1
 var headers=HBoxContainer.new()
 toolbar.add_child(headers)
 for pair in [["Name","name"],["Craft","skill"],["Draw","fame"],["Quote","fee"]]:
  var heading=pair[0]+(" ↓" if sort_desc else " ↑") if sort_key==pair[1] else pair[0]
  var h=btn(headers,heading,choose_sort.bind(pair[1]))
  h.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  h.size_flags_stretch_ratio=2.8 if pair[1]=="name" else 1.0
 if matches.is_empty(): label(body,"No matching talent.")
 for p in matches.slice(page*PAGE_SIZE,page*PAGE_SIZE+PAGE_SIZE):
  var line=HBoxContainer.new()
  line.mouse_filter=Control.MOUSE_FILTER_PASS
  body.add_child(line)
  var name_button=btn(line,p.name,talent_detail.bind(p))
  name_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  name_button.size_flags_stretch_ratio=2.8
  name_button.clip_text=true
  name_button.alignment=HORIZONTAL_ALIGNMENT_LEFT
  for value in [str(int(p.skill)),str(int(p.fame)),cash(fee(p))]:
   var cell=label(line,value,22)
   cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
   cell.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
func set_talent_page(value):
 page=max(0,value)
 draw_ui()
func talent_detail(p):
 toolbar.hide()
 scroller.scroll_vertical=0
 for c in body.get_children():
  body.remove_child(c)
  c.queue_free()
 label(body,p.name,32)
 label(body,"Simulated craft %d   |   Commercial draw %d   |   Quote %s" % [p.skill,p.fame,cash(fee(p))])
 var photo=String(p.get("photo",""))
 if not photo.is_empty():
  portrait=TextureRect.new()
  portrait.custom_minimum_size=Vector2(200,220)
  portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  body.add_child(portrait)
  attribution=label(body,"Loading Commons image and credits...",16)
  btn(body,"Original photo / license",func(): OS.shell_open("https://commons.wikimedia.org/wiki/File:"+photo.uri_encode()))
  var req=HTTPRequest.new()
  body.add_child(req)
  req.request_completed.connect(func(_r,code,_h,data):
   if code!=200 or not is_instance_valid(attribution): return
   var d=JSON.parse_string(data.get_string_from_utf8())
   if not d is Dictionary: return
   for entry in d.get("query",{}).get("pages",{}).values():
    var infos=entry.get("imageinfo",[])
    if infos.is_empty(): continue
    var info=infos[0]
    var meta=info.get("extmetadata",{})
    var artist=meta.get("Artist",{}).get("value","See original")
    var regex=RegEx.new()
    regex.compile("<[^>]+>")
    attribution.text=regex.sub(artist,"",true)+" | "+meta.get("LicenseShortName",{}).get("value","See original")
    var pic=HTTPRequest.new()
    body.add_child(pic)
    pic.request_completed.connect(func(_rr,c2,_hh,bytes):
     if c2!=200 or not is_instance_valid(portrait): return
     var image=Image.new()
     var err=image.load_jpg_from_buffer(bytes)
     if err!=OK: err=image.load_png_from_buffer(bytes)
     if err==OK: portrait.texture=ImageTexture.create_from_image(image))
    pic.request(info.get("thumburl",info.get("url",""))))
  req.request("https://commons.wikimedia.org/w/api.php?action=query&format=json&prop=imageinfo&iiprop=url%7Cextmetadata&iiurlwidth=250&titles="+("File:"+photo).uri_encode())
 else: label(body,"No licensed portrait reference available.")
 btn(body,"Attach to "+SLOTS[slot],func():
  for k in cast:
   if k!=SLOTS[slot] and cast[k].id==p.id: return
  cast[SLOTS[slot]]=p
  offers=[]
  go("Package"))
 btn(body,"Back to talent",draw_ui)
func studios():
 if project.is_empty(): label(body,"Acquire a screenplay first."); return
 if project.has("deal"):
  label(body,"Contract signed with "+project.deal.name+".")
  btn(body,"Continue production",go.bind("Production"))
  return
 if not cast.has("Director") or not cast.has("Lead"):
  label(body,"Attach a director and a lead actor before pitching.")
  btn(body,"Return to package",go.bind("Package"))
  return
 if offers.is_empty():
  btn(body,"Send package to studios (+2 weeks)",pitch_studios)
  if not report.is_empty(): label(body,report)
 else:
  offer_index=clampi(offer_index,0,offers.size()-1)
  var select_offer=OptionButton.new()
  select_offer.custom_minimum_size=Vector2(0,56)
  for offer in offers:
   select_offer.add_item("%s — %d%% net profit" % [offer.name,offer.share])
  select_offer.select(offer_index)
  select_offer.item_selected.connect(func(i):
   offer_index=i
   draw_ui())
  toolbar.add_child(select_offer)
  var nav=HBoxContainer.new()
  toolbar.add_child(nav)
  btn(nav,"Previous offer",func():
   offer_index=max(0,offer_index-1)
   draw_ui()).disabled=offer_index==0
  var count=label(nav,"Offer %d of %d" % [offer_index+1,offers.size()])
  count.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  count.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  btn(nav,"Next offer",func():
   offer_index=min(offers.size()-1,offer_index+1)
   draw_ui()).disabled=offer_index>=offers.size()-1
  var o=offers[offer_index]
  label(body,o.name,32)
  label(body,"Producer fee: %s  |  Net profit participation: %d%%" % [cash(o.advance),o.share],24)
  label(body,"Studio demand: "+o.demand,24)
  label(body,"Marketing capacity %d  |  Release strategy %d  |  Creative freedom %d" % [o.marketing,o.release,o.respect])
  btn(body,"ACCEPT OFFER — "+o.name,accept_offer.bind(o.duplicate(true)))
  btn(body,"Counteroffer (more backend, creative control)",counter_offer.bind(offer_index))
  if not report.is_empty(): label(body,report)
 var independent=btn(body,"Self-finance and release independently ("+cash(budget()*1.25)+")",accept_independent)
 independent.disabled=money<budget()*1.25
 if independent.disabled: label(body,"Insufficient capital for independent release.",18)
func pitch_studios():
 week+=2
 report=""
 for s in STUDIOS:
  if rng.randf()*100 < project.quality*0.42+cast.Lead.fame*0.30+rep*0.25:
   var demand="None"
   if rng.randi_range(0,100)>s[2]: demand=["Rewrite ending","Replace lead","Replace director"].pick_random()
   offers.append({"name":s[0],"marketing":s[1],"respect":s[2],"release":s[3],"share":rng.randi_range(8,28),"demand":demand,"advance":budget()*0.045,"indie":false})
 if offers.is_empty(): report="Every studio passed. Repackage and try again."
 go("Studios")
func counter_offer(i):
 if i<0 or i>=offers.size(): return
 var o=offers[i]
 if rng.randi_range(0,100)<rep+o.respect/3:
  o.share+=5
  o.demand="None"
  report=o.name+" accepted your counteroffer."
 else:
  report=o.name+" withdrew its offer."
  offers.remove_at(i)
 offer_index=clampi(i,0,max(0,offers.size()-1))
 save_game()
 draw_ui()
func accept_independent():
 if money>=budget()*1.25:
  accept_offer({"name":"Independent","marketing":40,"respect":100,"release":70,"share":100,"demand":"None","advance":0,"indie":true})
func accept_offer(o):
 if project.is_empty() or project.has("deal"): return
 if not cast.has("Director") or not cast.has("Lead"):
  report="A director and lead are required."
  draw_ui()
  return
 if o.indie and money<budget()*1.25: return
 if o.demand=="Rewrite ending": project.quality=max(20,project.quality+rng.randi_range(-18,8))
 if o.demand in ["Replace lead","Replace director"]:
  var key="Lead" if o.demand=="Replace lead" else "Director"
  var role="Actor" if key=="Lead" else "Director"
  var excluded=[]
  for p in cast.values(): excluded.append(p.id)
  var pool=[]
  for p in talent:
   if role in p.roles and not p.id in excluded: pool.append(p)
  if not pool.is_empty(): cast[key]=pool.pick_random()
 project.deal=o.duplicate(true)
 project.stage=0
 project.cost=budget()
 if o.indie: money-=project.cost*1.25
 else: money+=o.advance
 offers.clear()
 report="Contract signed with "+o.name+". Production is greenlit."
 go("Production")
func production():
 if not project.has("deal"): label(body,"Sign a distribution/financing deal first."); return
 var stages=["Pre-production","Principal photography","Post-production","Release"]
 label(body,project.title+" — "+stages[int(project.stage)],28)
 label(body,"Partner: "+project.deal.name+"  |  Production budget "+cash(project.cost))
 if int(project.stage)<3:
  btn(body,"Advance stage / resolve production",func():
   week+=rng.randi_range(4,12)
   var roll=rng.randi_range(0,99)
   if roll<18:
    var over=project.cost*0.08
    project.cost+=over
    if project.deal.indie: money-=over
    report="Unexpected delays and cost overruns."
   elif roll>83:
    project.quality=min(100,project.quality+5)
    report="Excellent work from the team."
   else: report="Production completed on schedule."
   project.stage+=1
   go("Production"))
 else: btn(body,"Release film and settle accounts",release_film)
 label(body,report)
func release_film():
 var d=project.deal
 var craft=0.0
 var fame=0.0
 for p in cast.values():
  craft+=p.skill
  fame+=p.fame
 craft/=max(1,cast.size())
 fame/=max(1,cast.size())
 var quality=clamp(project.quality*0.65+craft*0.35+rng.randf_range(-10,10),0,100)
 var marketing=clamp(d.marketing+rng.randi_range(-35,20),10,100)
 var timing=clamp(d.release+rng.randi_range(-45,20),10,100)
 var gross=project.cost*pow((project.appeal+fame+marketing+timing)/240.0,3)*rng.randf_range(0.35,3.8)
 var marketing_cost=project.cost*0.25 if d.indie else project.cost*marketing/130.0
 var net=gross*0.48-project.cost-marketing_cost
 var payout=gross*0.48 if d.indie else max(0,net)*d.share/100.0
 money+=payout
 rep=int(clamp(rep+(quality-60)/6+(5 if net>0 else -3),0,100))
 week+=8
 report="%s | Critics %.0f/100 | Box office %s | Marketing %.0f | Release timing %.0f | Producer receipts %s" % [project.title,quality,cash(gross),marketing,timing,cash(payout)]
 history.push_front(report)
 project={}
 cast={}
 go("Filmography")
func filmography():
 label(body,"YOUR FILMOGRAPHY",28)
 if history.is_empty(): label(body,"No released films yet.")
 for entry in history: label(body,entry)
