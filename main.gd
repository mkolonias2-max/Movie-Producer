extends Control
const GENRES=["Drama","Comedy","Action","Thriller","Horror","Sci-fi","Romance"]
const STUDIOS=["Universal Pictures","Warner Bros. Pictures","Paramount Pictures","Sony Pictures","Walt Disney Studios","Lionsgate","A24","Neon","Focus Features","Searchlight Pictures","Amazon MGM Studios","Netflix"]
const TYPES=["Guest","Supporting","Lead"]
const SAVE="user://agency-career.json"
const PAGE_SIZE=12
const ATTRS=["Charisma","Adaptability","Physical Acumen","Memorisation","Consistency","Emotional Range","Comic Timing","Improvisation","Vocal Control","Screen Presence","Chemistry","Professionalism"]
const SKILLS=["Bicycle riding","Horse riding","Motorcycle riding","Stunt performance","Stage combat","Swimming","Dancing","Singing","Accent work","Instrument playing","Driving","Martial arts"]
const STYLES={
 "Drama":["Emotional Range","Vocal Control","Consistency","Chemistry"],
 "Comedy":["Comic Timing","Improvisation","Charisma","Chemistry"],
 "Action":["Physical Acumen","Adaptability","Screen Presence","Consistency"],
 "Thriller":["Emotional Range","Screen Presence","Adaptability","Consistency"],
 "Horror":["Emotional Range","Physical Acumen","Vocal Control","Adaptability"],
 "Sci-fi":["Adaptability","Memorisation","Physical Acumen","Screen Presence"],
 "Romance":["Chemistry","Charisma","Emotional Range","Screen Presence"]}
const ARCHETYPES={
 "Character actor":["Adaptability","Emotional Range","Vocal Control"],
 "Natural comedian":["Comic Timing","Improvisation","Charisma"],
 "Action specialist":["Physical Acumen","Consistency","Screen Presence"],
 "Leading presence":["Screen Presence","Charisma","Chemistry"],
 "Technical performer":["Memorisation","Consistency","Professionalism"],
 "Versatile performer":["Adaptability","Improvisation","Emotional Range"],
 "Ensemble specialist":["Chemistry","Professionalism","Consistency"]}
var skill_filter="Any"
var affordable_only=false
var profile_train_key="Charisma"
const COMEDY=[
 ["The invisible co-star","Casting demands chemistry with a tennis ball. The tennis ball already has a better trailer.","Book a rehearsal","Ask for a human scene partner",350,4,-1,0,1],
 ["The prestige sandwich","The producer offers exposure, artistic fulfillment and half a sandwich. The other half is contingent on box office.","Insist on a proper fee","Charm the producer over lunch",0,3,-1,-1,2],
 ["Very method","The audition requires an authentic medieval accountant. Nobody knows what that means, including the director.","Hire a historical coach","Send a delightfully confused self-tape",600,4,0,1,0],
 ["The wrong red carpet","Your assistant sent the premiere invitation to a carpet showroom. The showroom has excellent lighting.","Make it a photo opportunity","Quietly arrange another invitation",150,1,3,2,0],
 ["Equal billing","The studio has offered three definitions of equal billing, none of which involve equal billing.","Demand a larger font","Trade billing for goodwill",0,3,-1,-1,2],
 ["An urgent callback","Casting calls to announce a callback, then calls to cancel it, then calls back about the cancellation.","Keep the afternoon free","Ask for a firm appointment",200,3,1,0,1],
 ["A very small epic","The script describes ten thousand soldiers. The production has budgeted for six actors and a fog machine.","Pitch the client's versatility","Recommend a less foggy project",0,1,3,2,0],
 ["The accidental audition","Casting uploaded a video of the office coffee machine instead of the audition sides. It has already received excellent feedback.","Request the correct sides","Send the perfect coffee-related pitch",0,2,1,0,2],
 ["The sequel to nothing","A studio wants your client to reprise a role in a film that was never made. They have already announced the sequel.","Ask to see the first script","Negotiate a two-picture deal",0,2,0,0,2],
 ["The dog gets top billing","The director insists the dog is the emotional center of the film. The dog has a dedicated stylist.","Negotiate above the dog","Accept the dog's star power",0,3,0,-1,2]
]
var rng=RandomNumberGenerator.new()
var talent=[]
var actors=[]
var clients={}
var roles=[]
var auditions=[]
var offers=[]
var jobs=[]
var history=[]
var relations={}
var event={}
var week=1
var money=100000.0
var rep=12
var report="Sign your first client."
var agency="The Agency"
var screen="Dashboard"
var search=""
var page=0
var sort_key="fame"
var sort_desc=true
var selected_client=""
var selected_role=""
var offer_index=0
var root_box: VBoxContainer
var toolbar: VBoxContainer
var body: VBoxContainer
var scroller: ScrollContainer
var portrait: TextureRect
var attribution: Label
func _ready():
 rng.randomize()
 load_talent()
 if not load_game(): refresh_roles()
 draw_ui()
func load_talent():
 var parsed=JSON.parse_string(FileAccess.get_file_as_string("res://data/talent.json"))
 if parsed is Array: talent=parsed
 for p in talent:
  if "Actor" in p.roles:
   ensure_actor(p)
   actors.append(p)
func ensure_actor(p):
 if p.has("attributes") and p.has("abilities"): return
 var local=RandomNumberGenerator.new()
 local.seed=abs(hash(str(p.id)+"-agency-profile-v1"))
 var archetypes=ARCHETYPES.keys()
 p.archetype=archetypes[local.randi_range(0,archetypes.size()-1)]
 p.attributes={}
 for k in ATTRS:
  var bonus=20 if k in ARCHETYPES[p.archetype] else 0
  p.attributes[k]=clampi(local.randi_range(32,86)+bonus,15,99)
 p.abilities={}
 for k in SKILLS:
  var chance=30
  if k=="Bicycle riding" or k=="Driving": chance=80
  if k=="Stunt performance" or k=="Martial arts": chance=17+int(p.attributes["Physical Acumen"]/4)
  if k=="Horse riding" or k=="Motorcycle riding": chance=28
  if local.randi_range(1,100)<=chance:
   p.abilities[k]=local.randi_range(35,90)
 p.specialty=GENRES[local.randi_range(0,GENRES.size()-1)]
func stat(p,k):
 return int(p.get("attributes",{}).get(k,50))
func practical(p,k):
 return int(p.get("abilities",{}).get(k,0))
func strongest(p):
 var best=ATTRS[0]
 for k in ATTRS:
  if stat(p,k)>stat(p,best): best=k
 return best
func cash(v):
 return "$%s" % str(int(round(float(v))))
func log_event(t):
 report=t
 history.push_front("Week %d — %s" % [week,t])
 if history.size()>300: history.pop_back()
func save_game():
 var f=FileAccess.open(SAVE,FileAccess.WRITE)
 if f: f.store_string(JSON.stringify({"agency":agency,"money":money,"rep":rep,"week":week,"clients":clients,"roles":roles,"auditions":auditions,"offers":offers,"jobs":jobs,"history":history,"relations":relations,"event":event,"report":report,"rng":str(rng.state)}))
func load_game():
 if not FileAccess.file_exists(SAVE): return false
 var d=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
 if not d is Dictionary: return false
 agency=d.get("agency","The Agency")
 money=d.money
 rep=int(d.rep)
 week=int(d.week)
 clients=d.clients
 roles=d.roles
 auditions=d.auditions
 offers=d.offers
 jobs=d.jobs
 history=d.history
 relations=d.relations
 event=d.get("event",{})
 report=d.report
 if d.has("rng"): rng.state=int(d.rng)
 for c in clients.values():
  var old_specialty=c.get("specialty","")
  ensure_actor(c)
  if old_specialty!="": c.specialty=old_specialty
 for r in roles: ensure_role(r)
 for a in auditions: ensure_role(a.role)
 for o in offers: ensure_role(o.role)
 for j in jobs: ensure_role(j.role)
 return true
func go(s):
 screen=s
 page=0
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
 b.custom_minimum_size=Vector2(0,64)
 b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 b.add_theme_font_size_override("font_size",21)
 b.mouse_filter=Control.MOUSE_FILTER_PASS
 b.action_mode=BaseButton.ACTION_MODE_BUTTON_RELEASE
 b.pressed.connect(fn)
 parent.add_child(b)
 return b
func draw_ui():
 for c in get_children():
  remove_child(c)
  c.queue_free()
 var bg=ColorRect.new()
 bg.color=Color("#151522")
 bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(bg)
 root_box=VBoxContainer.new()
 root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 root_box.offset_left=20
 root_box.offset_right=-20
 root_box.offset_top=10
 root_box.offset_bottom=-112
 root_box.add_theme_constant_override("separation",7)
 add_child(root_box)
 var header=HBoxContainer.new()
 root_box.add_child(header)
 var title=label(header,agency.to_upper()+"\nWEEK "+str(week),28)
 title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 label(root_box,"Capital %s  ·  Reputation %d\nClients %d/%d  ·  Offers %d" % [cash(money),rep,clients.size(),capacity(),offers.size()],23)
 var nav=GridContainer.new()
 nav.columns=3
 root_box.add_child(nav)
 for n in ["Dashboard","Talent","Clients","Casting","Offers","Diary"]:
  var tab=btn(nav,n,go.bind(n))
  tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  tab.disabled=n==screen
 toolbar=VBoxContainer.new()
 root_box.add_child(toolbar)
 scroller=ScrollContainer.new()
 scroller.size_flags_vertical=Control.SIZE_EXPAND_FILL
 scroller.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 scroller.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
 scroller.scroll_deadzone=16
 scroller.get_v_scroll_bar().custom_minimum_size.x=24
 root_box.add_child(scroller)
 body=VBoxContainer.new()
 body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 body.mouse_filter=Control.MOUSE_FILTER_PASS
 body.add_theme_constant_override("separation",8)
 scroller.add_child(body)
 match screen:
  "Dashboard": dashboard()
  "Talent": roster()
  "Clients": client_list()
  "Casting": casting()
  "Offers": offer_screen()
  "Diary": diary()
 var footer=btn(self,"ADVANCE WEEK  →  "+str(week+1) if event.is_empty() else "RESOLVE AGENCY EVENT  →",advance_week)
 footer.name="AdvanceWeek"
 footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
 footer.offset_left=20
 footer.offset_right=-20
 footer.offset_top=-96
 footer.offset_bottom=-16
 footer.custom_minimum_size=Vector2(0,80)
 footer.add_theme_font_size_override("font_size",28)
 var style=StyleBoxFlat.new()
 style.bg_color=Color("#b28a48")
 style.set_corner_radius_all(12)
 footer.add_theme_stylebox_override("normal",style)
 var pressed=style.duplicate()
 pressed.bg_color=Color("#876633")
 footer.add_theme_stylebox_override("pressed",pressed)
 footer.add_theme_stylebox_override("hover",style)
 footer.add_theme_color_override("font_color",Color("#10101a"))
 footer.add_theme_color_override("font_hover_color",Color("#10101a"))
 footer.add_theme_color_override("font_pressed_color",Color("#10101a"))
func capacity():
 return 5+int(rep/15)
func dashboard():
 label(body,report,25)
 if not event.is_empty():
  label(body,"AGENCY CRISIS: "+COMEDY[int(event.index)][0],28)
  var e=COMEDY[int(event.index)]
  var c=clients.get(event.client,{})
  label(body,"Client: "+c.get("name","Agency matter"))
  label(body,e[1],24)
  btn(body,e[2],resolve_event.bind(0))
  btn(body,e[3],resolve_event.bind(1))
  return
 label(body,"Your agency earns 10% of each completed acting contract. Weekly overhead: "+cash(overhead()))
 label(body,"Open roles: %d  |  Auditions pending: %d  |  Productions: %d" % [roles.size(),auditions.size(),jobs.size()])
 var edit=LineEdit.new()
 edit.text=agency
 edit.text_submitted.connect(func(t):
  agency=t.strip_edges()
  if agency.is_empty(): agency="The Agency"
  save_game()
  draw_ui())
 body.add_child(edit)
 btn(body,"Scout real actors",go.bind("Talent"))
 btn(body,"Find roles for clients",go.bind("Casting"))
 btn(body,"Review casting offers",go.bind("Offers"))
 label(body,"All acting ratings, casting opportunities and comedy scenarios are fictional game simulations, not biographical claims.",17)
func overhead():
 return 1000+clients.size()*120
func quote(p):
 return 500+pow(float(p.fame)/100.0,3)*24000
func filtered():
 var result=[]
 var needle=search.strip_edges().to_lower()
 for p in actors:
  if clients.has(p.id) or (not needle.is_empty() and not needle in p.name.to_lower()): continue
  if skill_filter!="Any" and practical(p,skill_filter)<40: continue
  if affordable_only and (p.fame>rep+55 or quote(p)>money): continue
  result.append(p)
 result.sort_custom(func(a,b):
  var av=sort_value(a,sort_key)
  var bv=sort_value(b,sort_key)
  if av==bv: return a.name.naturalnocasecmp_to(b.name)<0
  return av>bv if sort_desc else av<bv)
 return result
func sort_value(p,k):
 if k=="name": return p.name.to_lower()
 if k=="fee": return quote(p)
 if k in ATTRS: return stat(p,k)
 if k in SKILLS: return practical(p,k)
 return float(p.get(k,0))
func sort_by(k):
 if sort_key==k: sort_desc=not sort_desc
 else:
  sort_key=k
  sort_desc=k!="name" and k!="fee"
 page=0
 draw_ui()
func set_page(n):
 page=max(0,n)
 draw_ui()
func roster():
 var row=HBoxContainer.new()
 toolbar.add_child(row)
 var input=LineEdit.new()
 input.placeholder_text="Search real actors"
 input.text=search
 input.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 row.add_child(input)
 btn(row,"Search",func():
  search=input.text
  page=0
  draw_ui())
 input.text_submitted.connect(func(t):
  search=t
  page=0
  draw_ui())
 btn(row,"Clear",func():
  search=""
  page=0
  draw_ui())
 var filters=HBoxContainer.new()
 toolbar.add_child(filters)
 var skills=OptionButton.new()
 skills.fit_to_longest_item=false
 skills.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 skills.custom_minimum_size.y=54
 var skill_options=["Any"]+SKILLS
 for k in skill_options: skills.add_item("Any practical skill" if k=="Any" else k)
 skills.select(skill_options.find(skill_filter))
 skills.item_selected.connect(func(i):
  skill_filter=skill_options[i]
  page=0
  draw_ui())
 filters.add_child(skills)
 var available=CheckButton.new()
 available.text="Signable"
 available.button_pressed=affordable_only
 available.toggled.connect(func(on):
  affordable_only=on
  page=0
  draw_ui())
 filters.add_child(available)
 var sorts=HBoxContainer.new()
 toolbar.add_child(sorts)
 var selector=OptionButton.new()
 selector.fit_to_longest_item=false
 selector.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 selector.custom_minimum_size.y=54
 var keys=["name","fame","fee"]+ATTRS+SKILLS
 for k in keys: selector.add_item("Sort: "+("Name" if k=="name" else ("Fame" if k=="fame" else ("Cost" if k=="fee" else k))))
 selector.select(max(0,keys.find(sort_key)))
 selector.item_selected.connect(func(i): sort_by(keys[i]))
 sorts.add_child(selector)
 btn(sorts,"High ↓" if sort_desc else "Low ↑",sort_by.bind(sort_key))
 var matches=filtered()
 var pages=max(1,ceili(float(matches.size())/PAGE_SIZE))
 page=clampi(page,0,pages-1)
 var controls=HBoxContainer.new()
 toolbar.add_child(controls)
 btn(controls,"First",set_page.bind(0)).disabled=page==0
 btn(controls,"Prev",set_page.bind(page-1)).disabled=page==0
 var count=label(controls,"%d actors\n%d / %d" % [matches.size(),page+1,pages],20)
 count.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 btn(controls,"Next",set_page.bind(page+1)).disabled=page>=pages-1
 btn(controls,"Last",set_page.bind(pages-1)).disabled=page>=pages-1
 var headers=HBoxContainer.new()
 toolbar.add_child(headers)
 for pair in [["Name","name"],["Stat",sort_key if sort_key in ATTRS or sort_key in SKILLS else "Charisma"],["Fame","fame"],["Cost","fee"]]:
  var h=btn(headers,pair[0]+((" ↓" if sort_desc else " ↑") if sort_key==pair[1] else ""),sort_by.bind(pair[1]))
  h.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  h.size_flags_stretch_ratio=2.3 if pair[1]=="name" else (1.3 if pair[1]=="fee" else 0.8)
 for p in matches.slice(page*PAGE_SIZE,page*PAGE_SIZE+PAGE_SIZE):
  var line=HBoxContainer.new()
  line.mouse_filter=Control.MOUSE_FILTER_PASS
  body.add_child(line)
  var b=btn(line,p.name,profile.bind(p,false))
  b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  b.size_flags_stretch_ratio=2.3
  b.clip_text=true
  b.alignment=HORIZONTAL_ALIGNMENT_LEFT
  for i in range(3):
   var shown=sort_key if sort_key in ATTRS or sort_key in SKILLS else "Charisma"
   var v=[str(int(sort_value(p,shown))),str(int(p.fame)),cash(quote(p))][i]
   var l=label(line,v,20)
   l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
   l.size_flags_stretch_ratio=1.3 if i==2 else 0.8
   l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
func sign_client(p):
 if clients.has(p.id) or clients.size()>=capacity() or money<quote(p): return false
 if p.fame>rep+55:
  log_event(p.name+" is looking for a more established agency.")
  save_game()
  draw_ui()
  return false
 var c=p.duplicate(true)
 c.trust=65
 c.earnings=0.0
 c.credits=[]
 ensure_actor(c)
 c.training_week=0
 c.signed_week=week
 c.last_work=week
 c.prepared=0
 clients[c.id]=c
 money-=quote(p)
 log_event("Signed "+p.name+" to a 10% representation agreement.")
 go("Clients")
 return true
func profile(p,owned):
 toolbar.hide()
 scroller.scroll_vertical=0
 for c in body.get_children():
  body.remove_child(c)
  c.queue_free()
 label(body,p.name,30)
 label(body,"%s  ·  Fame %d  ·  Signing expense %s" % [p.archetype,p.fame,cash(quote(p))])
 if owned:
  label(body,"Trust %d | Preferred genre %s | Earnings %s | Credits %d" % [p.trust,p.specialty,cash(p.earnings),p.credits.size()])
  var train=OptionButton.new()
  train.fit_to_longest_item=false
  var choices=ATTRS+SKILLS
  for k in choices: train.add_item(k)
  train.select(max(0,choices.find(profile_train_key)))
  train.item_selected.connect(func(i): profile_train_key=choices[i])
  body.add_child(train)
  btn(body,"Train selected skill ($1000)",coach.bind(p.id)).disabled=money<1000 or p.get("training_week",0)==week or busy(p.id)
  btn(body,"Find roles",choose_client.bind(p.id))
  btn(body,"End representation",drop_client.bind(p.id)).disabled=busy(p.id)
  for credit in p.credits: label(body,credit,18)
 else:
  var b=btn(body,"Sign client — "+cash(quote(p)),sign_client.bind(p))
  b.disabled=clients.size()>=capacity() or money<quote(p) or p.fame>rep+55
  if p.fame>rep+55: label(body,"Agency reputation too low to attract this actor.")
 btn(body,"Back",draw_ui)
 label(body,"ACTING ATTRIBUTES",25)
 var stats=GridContainer.new()
 stats.columns=2
 body.add_child(stats)
 for k in ATTRS:
  var item=label(stats,"%s  %d" % [k,stat(p,k)],21)
  item.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 label(body,"PRACTICAL SKILLS",25)
 for k in SKILLS:
  var level=practical(p,k)
  label(body,"%s — %s" % [k,("Not trained" if level==0 else str(level)+"/100")],20)
 label(body,"Ratings and qualifications are simulated, not verified real-world abilities.",17)
 var photo=String(p.get("photo",""))
 if not photo.is_empty():
  portrait=TextureRect.new()
  portrait.custom_minimum_size=Vector2(200,300)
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
func coach(id):
 if money<1000 or not clients.has(id) or busy(id): return
 var c=clients[id]
 if c.get("training_week",0)==week: return
 money-=1000
 c.training_week=week
 if profile_train_key in ATTRS:
  c.attributes[profile_train_key]=min(100,stat(c,profile_train_key)+rng.randi_range(1,3))
 elif profile_train_key in SKILLS:
  c.abilities[profile_train_key]=min(100,practical(c,profile_train_key)+rng.randi_range(8,15))
 c.prepared=min(15,c.prepared+4)
 c.trust=min(100,c.trust+2)
 log_event(c.name+" trained "+profile_train_key+".")
 save_game()
 profile(c,true)
func client_list():
 if clients.is_empty():
  label(body,"No clients yet.")
  btn(body,"Scout actors",go.bind("Talent"))
 for c in clients.values():
  var status="Booked" if busy(c.id) else "Available"
  btn(body,c.name,profile.bind(c,true))
  label(body,"%s · %s %d\nFame %d · Trust %d · %s" % [c.archetype,strongest(c),stat(c,strongest(c)),c.fame,c.trust,status],20)
func busy(id):
 for j in jobs:
  if j.client==id: return true
 return false
func drop_client(id):
 if not clients.has(id) or busy(id): return
 var name=clients[id].name
 for i in range(auditions.size()-1,-1,-1):
  if auditions[i].client==id: auditions.remove_at(i)
 for i in range(offers.size()-1,-1,-1):
  if offers[i].client==id: offers.remove_at(i)
 clients.erase(id)
 log_event("Representation ended: "+name)
 go("Clients")
func refresh_roles():
 for i in range(12):
  var tier=rng.randi_range(0,2)
  var title=["Last","Silent","Midnight","Broken","Second","Lost","Secret","Other"][rng.randi_range(0,7)]+" "+["Signal","Witness","Harbor","Empire","Garden","Season","Promise","Hour"][rng.randi_range(0,7)]
  var studio=STUDIOS[rng.randi_range(0,STUDIOS.size()-1)]
  var genre=GENRES[rng.randi_range(0,GENRES.size()-1)]
  var pay=rng.randi_range(3500,18000)*(tier+1)*(tier+1)
  var role={"id":"%d-%d" % [week,i],"title":title,"studio":studio,"genre":genre,"tier":tier,"pay":pay,"need":rng.randi_range(42,65)+tier*10,"fame_need":tier*18,"duration":rng.randi_range(1,3)+tier*2,"deadline":week+2}
  ensure_role(role)
  roles.append(role)
func ensure_role(r):
 if r.has("requirements"): return
 var local=RandomNumberGenerator.new()
 local.seed=abs(hash(str(r.id)+"-casting-v1"))
 var keys=STYLES.get(r.genre,STYLES["Drama"]).duplicate()
 var primary=keys[local.randi_range(0,keys.size()-1)]
 keys.erase(primary)
 var secondary=keys[local.randi_range(0,keys.size()-1)]
 r.requirements={primary:int(r.need),secondary:max(30,int(r.need)-8),"Memorisation":max(30,int(r.need)-12)}
 r.character={"Drama":["Grieving parent","Courtroom witness","Estranged sibling"],"Comedy":["Deadpan colleague","Chaotic roommate","Awkward host"],"Action":["Escape driver","Bodyguard","Mounted scout"],"Thriller":["Undercover investigator","Unreliable witness","Negotiator"],"Horror":["Terrified survivor","Ominous caretaker","Sceptical doctor"],"Sci-fi":["Pilot","Alien diplomat","Engineer"],"Romance":["Charming stranger","Dance partner","Reserved romantic"]}.get(r.genre,["Character"])[local.randi_range(0,2)]
 r.required_skill=""
 r.skill_min=0
 var options=[]
 match r.genre:
  "Action": options=["Stunt performance","Driving","Martial arts","Horse riding","Motorcycle riding","Stage combat"]
  "Drama": options=["Accent work","Instrument playing","Horse riding"]
  "Comedy": options=["Singing","Bicycle riding","Dancing"]
  "Romance": options=["Dancing","Singing","Bicycle riding"]
  "Thriller": options=["Driving","Accent work","Swimming"]
  "Horror": options=["Stage combat","Swimming","Stunt performance"]
  "Sci-fi": options=["Stage combat","Stunt performance","Accent work"]
 if r.character=="Mounted scout":
  r.required_skill="Horse riding"
 elif r.character=="Escape driver":
  r.required_skill="Driving"
 elif r.character=="Dance partner":
  r.required_skill="Dancing"
 elif local.randf()<0.45:
  r.required_skill=options[local.randi_range(0,options.size()-1)]
 if r.required_skill!="": r.skill_min=40+int(r.tier)*10
func choose_client(id):
 selected_client=id
 go("Casting")
func fit(c,r):
 ensure_role(r)
 if not qualified(c,r): return 0
 var margin=0.0
 for k in r.requirements: margin+=stat(c,k)-int(r.requirements[k])
 margin/=max(1,r.requirements.size())
 var commercial=(c.fame-r.fame_need)*0.10 if int(r.tier)==2 else 0.0
 var prep=stat(c,"Professionalism")*0.06+c.prepared
 return clampi(int(42+margin*1.25+commercial+(6 if c.specialty==r.genre else 0)+rep*0.12+relations.get(r.studio,0)*0.30+prep),3,95)
func qualified(c,r):
 var k=r.get("required_skill","")
 return k=="" or practical(c,k)>=int(r.get("skill_min",0))
func performance(c,r):
 var total=0.0
 for k in r.requirements: total+=stat(c,k)
 total/=max(1,r.requirements.size())
 var variance=max(3,roundi((100-stat(c,"Consistency"))*0.35))
 return clampi(roundi(total)+rng.randi_range(-variance,variance),0,100)
func pending(id,rid):
 for a in auditions:
  if a.client==id and a.role.id==rid: return true
 for o in offers:
  if o.client==id and o.role.id==rid: return true
 return false
func casting():
 if clients.is_empty():
  label(body,"Sign clients before submitting auditions.")
  return
 var selector=OptionButton.new()
 selector.fit_to_longest_item=false
 selector.custom_minimum_size.y=64
 toolbar.add_child(selector)
 var keys=clients.keys()
 if not clients.has(selected_client): selected_client=keys[0]
 for id in keys: selector.add_item(clients[id].name)
 selector.select(keys.find(selected_client))
 selector.item_selected.connect(func(i):
  selected_client=keys[i]
  draw_ui())
 var c=clients[selected_client]
 label(toolbar,"CASTING CALLS — "+c.name,24)
 if busy(c.id): label(body,"Client currently booked; finish filming first.")
 var available=roles.duplicate()
 available.sort_custom(func(a,b): return fit(c,a)>fit(c,b))
 for r in available:
  label(body,r.title+" — "+TYPES[int(r.tier)],26)
  label(body,r.studio+"  ·  "+r.genre,21)
  label(body,"%s  ·  %d weeks\nEstimated audition chance: %d%%" % [cash(r.pay),r.duration,fit(c,r)],22)
  label(body,"Character: "+r.character,22)
  var details=[]
  for k in r.requirements: details.append("%s %d/%d" % [k,stat(c,k),r.requirements[k]])
  label(body," · ".join(details),20)
  if r.required_skill!="": label(body,"Required: %s %d+ (client %d)" % [r.required_skill,r.skill_min,practical(c,r.required_skill)],20)
  var b=btn(body,"Submit audition ($150)" if qualified(c,r) else "Missing required skill",submit.bind(c.id,r.id))
  b.disabled=busy(c.id) or pending(c.id,r.id) or money<150 or not qualified(c,r)
func submit(id,rid):
 if not clients.has(id) or busy(id) or pending(id,rid) or money<150: return false
 for r in roles:
  if r.id==rid and r.deadline>=week and qualified(clients[id],r):
   money-=150
   auditions.append({"client":id,"role":r.duplicate(true),"due":week+1})
   log_event("Submitted "+clients[id].name+" for "+r.title+".")
   save_game()
   draw_ui()
   return true
 return false
func offer_screen():
 if offers.is_empty():
  label(body,"No offers. Submit auditions and advance a week.")
  return
 offer_index=clampi(offer_index,0,offers.size()-1)
 var sel=OptionButton.new()
 sel.fit_to_longest_item=false
 sel.custom_minimum_size.y=64
 toolbar.add_child(sel)
 for o in offers: sel.add_item(clients.get(o.client,{}).get("name","Client")+" — "+o.role.title)
 sel.select(offer_index)
 sel.item_selected.connect(func(i):
  offer_index=i
  draw_ui())
 var o=offers[offer_index]
 label(body,o.role.title+" — "+TYPES[int(o.role.tier)],30)
 label(body,clients[o.client].name+" | "+o.role.studio,24)
 label(body,"Actor fee "+cash(o.pay)+" | Agency commission "+cash(o.pay*0.10)+" | Shoot %d weeks" % o.role.duration)
 label(body,"Offer expires week "+str(int(o.expires)))
 btn(body,"ACCEPT CONTRACT",accept_offer.bind(offer_index)).disabled=busy(o.client)
 btn(body,"Counteroffer +20%",counter.bind(offer_index)).disabled=o.get("countered",false)
 btn(body,"Decline",decline.bind(offer_index))
func accept_offer(i):
 if i<0 or i>=offers.size(): return false
 var o=offers[i]
 if not clients.has(o.client) or busy(o.client) or o.expires<week: return false
 jobs.append({"client":o.client,"role":o.role,"pay":o.pay,"due":week+int(o.role.duration)})
 offers.remove_at(i)
 for n in range(offers.size()-1,-1,-1):
  if offers[n].client==o.client or offers[n].role.id==o.role.id: offers.remove_at(n)
 for n in range(auditions.size()-1,-1,-1):
  if auditions[n].role.id==o.role.id: auditions.remove_at(n)
 for n in range(roles.size()-1,-1,-1):
  if roles[n].id==o.role.id: roles.remove_at(n)
 clients[o.client].trust=min(100,clients[o.client].trust+5)
 clients[o.client].last_work=week
 log_event("Contract signed: "+clients[o.client].name+" in "+o.role.title+".")
 go("Clients")
 return true
func counter(i):
 if i<0 or i>=offers.size(): return
 var o=offers[i]
 if o.get("countered",false): return
 if rng.randi_range(1,100)<clampi(35+rep+int(relations.get(o.role.studio,0)),15,90):
  o.pay=int(o.pay*1.2)
  o.countered=true
  log_event("The studio accepted your counteroffer.")
 else:
  offers.remove_at(i)
  log_event("The studio withdrew the offer. Negotiation is an art, apparently.")
 save_game()
 draw_ui()
func decline(i):
 if i<0 or i>=offers.size(): return
 offers.remove_at(i)
 save_game()
 draw_ui()
func advance_week():
 if not event.is_empty():
  go("Dashboard")
  return
 week+=1
 money-=overhead()
 for i in range(jobs.size()-1,-1,-1):
  var j=jobs[i]
  if j.due>week: continue
  var c=clients[j.client]
  money+=j.pay*0.1
  c.earnings+=j.pay*0.9
  var review=performance(c,j.role)
  c.fame=clampi(int(c.fame)+(3 if review>=75 else 1),0,100)
  c.trust=min(100,c.trust+3)
  c.last_work=week
  c.credits.append("%s — %s | Review %d/100 | Fee %s" % [j.role.title,TYPES[int(j.role.tier)],review,cash(j.pay)])
  rep=min(100,rep+1+(1 if review>=80 else 0))
  relations[j.role.studio]=min(40,relations.get(j.role.studio,0)+3)
  log_event(c.name+" wrapped "+j.role.title+". Commission: "+cash(j.pay*0.1))
  jobs.remove_at(i)
 for i in range(auditions.size()-1,-1,-1):
  var a=auditions[i]
  if a.due>week: continue
  var c=clients.get(a.client,{})
  if not c.is_empty() and not busy(a.client):
   if rng.randi_range(1,100)<=fit(c,a.role):
    offers.append({"client":a.client,"role":a.role,"pay":a.role.pay,"expires":week+2,"countered":false})
    log_event(c.name+" received an offer for "+a.role.title+".")
   else:
    log_event(c.name+" missed out on "+a.role.title+".")
   c.prepared=max(0,c.prepared-3)
  auditions.remove_at(i)
 for i in range(offers.size()-1,-1,-1):
  if offers[i].expires<week: offers.remove_at(i)
 for i in range(roles.size()-1,-1,-1):
  if roles[i].deadline<week: roles.remove_at(i)
 refresh_roles()
 for id in clients.keys():
  var c=clients[id]
  if not busy(id) and week-c.last_work>4:
   c.trust=max(0,c.trust-3)
   if c.trust<=10:
    var name=c.name
    drop_client(id)
    log_event(name+" left the agency after a long dry spell.")
 if not clients.is_empty() and rng.randf()<0.45:
  var keys=clients.keys()
  event={"index":rng.randi_range(0,COMEDY.size()-1),"client":keys[rng.randi_range(0,keys.size()-1)]}
 go("Dashboard")
func resolve_event(choice):
 if event.is_empty(): return
 var e=COMEDY[int(event.index)]
 var cost=e[4] if choice==0 else 0
 if money<cost:
  log_event("Not enough money for that response.")
  draw_ui()
  return
 money-=cost
 var c=clients.get(event.client,{})
 if not c.is_empty(): c.trust=clampi(int(c.trust)+int(e[5+choice]),0,100)
 rep=clampi(rep+int(e[7+choice]),0,100)
 log_event(e[0]+": "+e[2+choice]+".")
 event={}
 go("Dashboard")
func diary():
 label(body,"AGENCY DIARY",28)
 for entry in history: label(body,entry,20)
