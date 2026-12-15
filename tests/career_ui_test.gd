extends SceneTree
var game
func _initialize():
 call_deferred("run_test")
func check(condition, message):
 if not condition:
  push_error(message)
  quit(1)
 return condition
func button_with_text(node, prefix):
 if node is Button and node.text.begins_with(prefix): return node
 for c in node.get_children():
  var found=button_with_text(c,prefix)
  if found!=null: return found
 return null
func run_test():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 await process_frame
 if not check(game.talent.size()==23533,"Real roster missing"): return
 game.project={"title":"Test Film","genre":"Drama","quality":80,"appeal":70,"base":500000,"price":50000}
 game.slot=1
 game.search=""
 game.sort_key="skill"
 game.sort_desc=true
 var people=game.filtered_talent()
 if not check(people.size()>10000,"Actor filter failed"): return
 for i in range(1,people.size()):
  if not check(people[i-1].skill>=people[i].skill,"Craft sort out of order"): return
 game.sort_key="fee"
 game.sort_desc=false
 people=game.filtered_talent()
 for i in range(1,people.size()):
  if not check(game.fee(people[i-1])<=game.fee(people[i]),"Quote sort out of order"): return
 game.screen="Talent"
 game.draw_ui()
 await process_frame
 if not check(button_with_text(game,"Next")!=null,"Missing fixed pagination"): return
 button_with_text(game,"Next").pressed.emit()
 if not check(game.page==1,"Pagination callback failed"): return
 var director={}
 for p in game.talent:
  if "Director" in p.roles:
   director=p
   break
 var lead=people[0]
 if lead.id==director.id: lead=people[1]
 for demand in ["None","Rewrite ending","Replace lead","Replace director"]:
  game.project={"title":"Test Film","genre":"Drama","quality":80,"appeal":70,"base":500000,"price":50000}
  game.cast={"Director":director,"Lead":lead}
  game.money=2500000
  game.offers=[{"name":"A24","marketing":52,"respect":91,"release":76,"share":20,"demand":demand,"advance":50000,"indie":false}]
  game.go("Studios")
  await process_frame
  var accept=button_with_text(game,"ACCEPT OFFER")
  if not check(accept!=null,"Accept button missing"): return
  accept.pressed.emit()
  if not check(game.project.has("deal") and game.project.deal.name=="A24","Acceptance failed: "+demand): return
  if not check(game.screen=="Production" and game.money==2550000 and game.offers.is_empty(),"Incorrect state after acceptance"): return
  if not check(game.load_game() and game.project.has("deal"),"Accepted deal did not persist"): return
  if demand=="Replace lead" and not check(game.cast.Lead.id!=lead.id,"Lead replacement failed"): return
  if demand=="Replace director" and not check(game.cast.Director.id!=director.id,"Director replacement failed"): return
 print("PASS: talent sorting, pagination, all studio demand variants and persisted acceptance")
 quit(0)
