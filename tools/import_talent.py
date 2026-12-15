#!/usr/bin/env python3
"""Build a CC0 talent index from Wikidata, with individually licensed Commons portrait references."""
import json, pathlib, time, urllib.parse, urllib.request, hashlib, sys, urllib.error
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
def request(query, attempts=2):
    data=urllib.parse.urlencode({"query":PREFIXES+query}).encode()
    for attempt in range(attempts):
        for endpoint in ENDPOINTS:
            try:
                req=urllib.request.Request(endpoint,data=data,headers={"User-Agent":AGENT,"Accept":"application/sparql-results+json","Content-Type":"application/x-www-form-urlencoded"})
                with urllib.request.urlopen(req,timeout=100) as r:
                    return json.load(r)["results"]["bindings"]
            except Exception as e:
                print(endpoint,"retry",attempt,e,flush=True)
                if isinstance(e, urllib.error.HTTPError) and e.code == 429:
                    delay=e.headers.get("Retry-After","")
                    if delay.isdigit(): time.sleep(min(120,int(delay)))
        time.sleep(5*(attempt+1))
    raise RuntimeError("Both Wikidata query endpoints failed")
def value(row,key):
    return row.get(key,{}).get("value","")
def import_role(role,ids,limit,people):
    # Query the indexed occupation directly; avoid global string sorts and
    # repeated anti-joins over hundreds of thousands of people.
    # QLever efficiently orders by sitelinks so recognizable talent is included.
    occupations=" ".join("wd:"+x for x in ids)
    def query_for(n, offset=0):
        return f"""
SELECT ?person ?name ?birth ?photo ?links WHERE {{
  {{ SELECT DISTINCT ?person ?links WHERE {{
      VALUES ?occupation {{ {occupations} }}
      ?person wdt:P106 ?occupation; wikibase:sitelinks ?links.
      FILTER NOT EXISTS {{ ?person wdt:P570 ?death }}
    }} ORDER BY DESC(?links) ?person LIMIT {n} OFFSET {offset} }}
  ?person rdfs:label ?name. FILTER(LANG(?name)="en")
  OPTIONAL {{ ?person wdt:P569 ?birth }}
  OPTIONAL {{ ?person wdt:P18 ?photo }}
}}
"""
    try:
        rows=request(query_for(limit), attempts=1)
    except RuntimeError:
        print('Bulk query failed; switching to smaller pages',flush=True)
        rows=[]
        for offset in range(0,limit,500):
            rows.extend(request(query_for(min(500,limit-offset),offset), attempts=4))
            time.sleep(2)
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
def part(role):
    people={}
    ids,limit=ROLES[role]
    import_role(role,ids,limit,people)
    if len(people)<min(1000,int(limit*0.6)):
        raise RuntimeError(f"Too few {role}: {len(people)}")
    directory=ROOT/"data"/"parts"
    directory.mkdir(parents=True,exist_ok=True)
    (directory/(role+".json")).write_text(json.dumps(list(people.values()),ensure_ascii=False,separators=(",",":")),encoding="utf-8")
def main():
    if len(sys.argv)>1 and sys.argv[1] in ROLES:
        part(sys.argv[1])
        return
    people={}
    for role in ROLES:
        file=ROOT/"data"/"parts"/(role+".json")
        if not file.exists():
            if len(sys.argv)>1 and sys.argv[1]=="--merge": raise RuntimeError(f"Missing role {role}")
            part(role)
        for p in json.loads(file.read_text(encoding="utf-8")):
            old=people.setdefault(p["id"],p)
            for r in p["roles"]:
                if r not in old["roles"]: old["roles"].append(r)
            if p["photo"] and not old["photo"]: old["photo"]=p["photo"]
    actors=sum("Actor" in p["roles"] for p in people.values())
    crew=sum(any(r!="Actor" for r in p["roles"]) for p in people.values())
    if actors<3000 or crew<2000: raise RuntimeError(f"Roster incomplete: {actors} actors and {crew} crew")
    OUT.parent.mkdir(exist_ok=True,parents=True)
    OUT.write_text(json.dumps(sorted(people.values(),key=lambda x:(-x["fame"],x["name"])),ensure_ascii=False,separators=(",",":")),encoding="utf-8")
    print("Roster:",len(people),"portraits:",sum(bool(p["photo"]) for p in people.values()))
if __name__=="__main__": main()
