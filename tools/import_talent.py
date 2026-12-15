#!/usr/bin/env python3
"""Build a CC0 talent index from Wikidata, with individually licensed Commons portrait references."""
import json, pathlib, time, urllib.parse, urllib.request, hashlib
ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "data" / "talent.json"
AGENT = "AboveTheLineGame/0.1 (https://github.com/mkolonias2-max/Movie-Producer)"
ROLES = {
    "Actor": (["Q10800557"], 16000),
    "Director": (["Q2526255"], 4000),
    "Writer": (["Q28389"], 3000),
    "Cinematographer": (["Q222344"], 2000),
    "Editor": (["Q7042855"], 2000),
    "Composer": (["Q1415090"], 2000),
    "Producer": (["Q3282637"], 3000),
}
PREFIXES="""PREFIX wd: <http://www.wikidata.org/entity/>
PREFIX wdt: <http://www.wikidata.org/prop/direct/>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
PREFIX wikibase: <http://wikiba.se/ontology#>
"""
ENDPOINTS=["https://qlever.dev/api/wikidata","https://query.wikidata.org/sparql"]
def request(query):
    data=urllib.parse.urlencode({"query":PREFIXES+query}).encode()
    for attempt in range(3):
        for endpoint in ENDPOINTS:
            try:
                req=urllib.request.Request(endpoint,data=data,headers={"User-Agent":AGENT,"Accept":"application/sparql-results+json","Content-Type":"application/x-www-form-urlencoded"})
                with urllib.request.urlopen(req,timeout=100) as r:
                    return json.load(r)["results"]["bindings"]
            except Exception as e:
                print(endpoint,"retry",attempt,e,flush=True)
        time.sleep(5*(attempt+1))
    raise RuntimeError("Both Wikidata query endpoints failed")
def value(row,key):
    return row.get(key,{}).get("value","")
def import_role(role,ids,limit,people):
    # Query the indexed occupation directly; avoid global string sorts and
    # repeated anti-joins over hundreds of thousands of people.
    # QLever efficiently orders by sitelinks so recognizable talent is included.
    occupations=" ".join("wd:"+x for x in ids)
    query=f"""
SELECT ?person ?name ?birth ?photo ?links WHERE {{
  {{ SELECT DISTINCT ?person ?links WHERE {{
      VALUES ?occupation {{ {occupations} }}
      ?person wdt:P106 ?occupation; wikibase:sitelinks ?links.
      FILTER NOT EXISTS {{ ?person wdt:P570 ?death }}
    }} ORDER BY DESC(?links) ?person LIMIT {limit} }}
  ?person rdfs:label ?name. FILTER(LANG(?name)="en")
  OPTIONAL {{ ?person wdt:P569 ?birth }}
  OPTIONAL {{ ?person wdt:P18 ?photo }}
}}
"""
    rows=request(query)
    seen=set()
    for row in rows:
        uri=value(row,"person")
        qid=uri.rsplit("/",1)[-1]
        name=value(row,"name")
        if not name or name==qid: continue
        birth=value(row,"birth")
        year=int(birth[:4]) if birth[:4].isdigit() else 0
        if year and not 1920<=year<=2008: continue
        links=int(value(row,"links") or 0)
        photo=urllib.parse.unquote(value(row,"photo").rsplit("/",1)[-1])
        seed=int(hashlib.sha256(qid.encode()).hexdigest()[:8],16)
        person=people.setdefault(qid,{"id":qid,"name":name,"birth":year,"roles":[],"photo":photo,"fame":min(99,20+int(links**0.72*3)),"skill":55+seed%40})
        if role not in person["roles"]: person["roles"].append(role)
        if photo and not person["photo"]: person["photo"]=photo
        seen.add(qid)
    print(role,len(seen),"unique overall",len(people),flush=True)
    time.sleep(1)
def main():
    people={}
    for role,(ids,limit) in ROLES.items():
        import_role(role,ids,limit,people)
    actors=sum("Actor" in p["roles"] for p in people.values())
    crew=sum(any(r!="Actor" for r in p["roles"]) for p in people.values())
    if actors<3000 or crew<2000: raise RuntimeError(f"Roster incomplete: {actors} actors and {crew} crew")
    OUT.parent.mkdir(exist_ok=True)
    OUT.write_text(json.dumps(sorted(people.values(),key=lambda x:(-x["fame"],x["name"])),ensure_ascii=False,separators=(",",":")),encoding="utf-8")
    print("Roster:",len(people),"portraits:",sum(bool(p["photo"]) for p in people.values()))
if __name__=="__main__": main()
