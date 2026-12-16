extends SceneTree
var game
func _initialize():
 call_deferred("run_test")
func check(condition,message):
 if not condition:
  push_error(message)
  quit(1)
 return condition
func button_with_text(node,prefix):
 if node is Button and node.text.begins_with(prefix): return node
 for c in node.get_children():
  var found=button_with_text(c,prefix)
  if found!=null: return found
 return null
func run_test():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 await process_frame
 if not check(ProjectSettings.get_setting("display/window/handheld/orientation")==1,"Android portrait lock missing"): return
 if not check(ProjectSettings.get_setting("display/window/size/viewport_width")==720 and ProjectSettings.get_setting("display/window/size/viewport_height")==1280,"Portrait viewport missing"): return
 game.go("Talent")
 await process_frame
 await process_frame
 var footer=game.get_node_or_null("AdvanceWeek")
 if not check(footer!=null and footer.is_visible_in_tree() and footer.get_parent()==game,"Advance Week button missing or inside scroll"): return
 if not check(footer.get_global_rect().end.y<=game.size.y and footer.get_global_rect().position.y>=0,"Advance Week button outside viewport"): return
 var first_week=game.week
 footer.pressed.emit()
 if not check(game.week==first_week+1,"Advance Week button did not advance time"): return
 game.go("Talent")
 await process_frame
 await process_frame
 if not check(game.root_box.get_combined_minimum_size().x<=680,"Talent controls exceed portrait width"): return
 if not check(game.talent.size()==23533 and game.actors.size()>15000,"Real actors missing"): return
 game.sort_key="Charisma"
 var people=game.filtered()
 for i in range(1,people.size()):
  if not check(game.stat(people[i-1],"Charisma")>=game.stat(people[i],"Charisma"),"Charisma sort failed"): return
 var p={}
 for a in people:
  if a.fame<=67:
   p=a
   break
 if not check(not p.is_empty(),"No attainable actors"): return
 if not check(game.sign_client(p),"Signing failed"): return
 if not check(game.clients.has(p.id),"Client missing"): return
 var r=game.roles[0]
 r.required_skill="Horse riding"
 r.skill_min=60
 var client=game.clients[p.id]
 client.abilities["Horse riding"]=0
 if not check(game.fit(client,r)==0 and not game.submit(p.id,r.id),"Missing riding skill did not block casting"): return
 client.abilities["Horse riding"]=80
 if not check(game.qualified(client,r),"Qualified rider blocked"): return
 for k in r.requirements: client.attributes[k]=35
 var low=game.fit(client,r)
 for k in r.requirements: client.attributes[k]=95
 if not check(game.fit(client,r)>low,"Attributes do not affect role fit"): return
 game.profile_train_key="Memorisation"
 client.attributes["Memorisation"]=50
 game.coach(p.id)
 if not check(client.attributes["Memorisation"]>50,"Targeted coaching failed"): return
 var trained=client.attributes["Memorisation"]
 game.coach(p.id)
 if not check(client.attributes["Memorisation"]==trained,"Repeated training in same week"): return
 if not check(game.submit(p.id,r.id),"Audition submission failed"): return
 if not check(not game.submit(p.id,r.id),"Duplicate audition accepted"): return
 game.auditions=[]
 game.offers=[{"client":p.id,"role":r,"pay":100000,"expires":game.week+2,"countered":false}]
 game.go("Offers")
 await process_frame
 var b=button_with_text(game,"ACCEPT CONTRACT")
 if not check(b!=null,"Contract button missing"): return
 b.pressed.emit()
 if not check(game.jobs.size()==1 and game.offers.is_empty(),"Contract acceptance failed"): return
 game.jobs[0].due=game.week+1
 var before=game.money
 var overhead=game.overhead()
 game.advance_week()
 if not check(game.money==before-overhead+10000,"Commission settlement failed"): return
 if not check(game.clients[p.id].credits.size()==1 and game.clients[p.id].earnings==90000,"Client filmography or earnings missing"): return
 game.event={"index":0,"client":p.id}
 var trust=game.clients[p.id].trust
 game.resolve_event(0)
 if not check(game.event.is_empty() and game.clients[p.id].trust==min(100,trust+4),"Comedy choice failed"): return
 if not check(game.load_game() and game.clients.has(p.id) and game.clients[p.id].credits.size()==1,"Save persistence failed"): return
 print("PASS: talent sorting, representation, auditions, acceptance, commission, comedy and persistence")
 quit(0)
