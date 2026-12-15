#!/usr/bin/env python3
"""Build a CC0 talent index from Wikidata, with individually licensed Commons portrait references."""
import json, pathlib, time, urllib.parse, urllib.request, hashlib
ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "data" / "talent.json"
AGENT = "AboveTheLineGame/0.1 (https://github.com/mkolonias2-max/Movie-Producer)"
ROLES = {
    "Actor": (["Q10800557","Q33999"], 16000),
    "Director": (["Q2526255"], 4000),
    "Writer": (["Q28389"], 3000),
    "Cinematographer": (["Q222344"], 2000),
    "Editor": (["Q7042855"], 2000),
    "Composer": (["Q1415090","Q36834"], 2000),
    "Producer": (["Q3282637"], 3000),
}
def request(query):
    data = urllib.parse.urlencode({"query":query,"format":"json"}).encode()
    for attempt in range(4):
        try:
            req=urllib.request.Request("https://query.wikidata.org/sparql",data=data,headers={"User-Agent":AGENT,"Accept":"application/sparql-results+json"})
            with urllib.request.urlopen(req,timeout=100) as r:
                return json.load(r)["results"]["bindings"]
        except Exception as e:
            print("Retry",attempt,e,flush=True)
            time.sleep(5*(attempt+1))
    raise RuntimeError("Wikidata query failed")
def value(row,key):
    return row.get(key,{}).get("value","")
def import_role(role,ids,limit,people):
    # Select a bounded batch before retrieving labels, images and biographical details.
    # Keyset pagination avoids increasingly expensive OFFSET scans.
    cursor=""
    count=0
    while count<limit:
        n=min(500,limit-count)
        occupations=" ".join("wd:"+x for x in ids)
        after=f'FILTER(STR(?person) > "{cursor}")' if cursor else ""
        query=f"""
SELECT ?person ?name ?birth ?photo ?links WHERE {{
  {{ SELECT DISTINCT ?person WHERE {{
      ?person rdfs:label ?englishName. FILTER(LANG(?englishName)="en")
      VALUES ?occupation {{ {occupations} }}
      ?person wdt:P106 ?occupation; wdt:P31 wd:Q5.
      FILTER NOT EXISTS {{ ?person wdt:P570 ?death }}
      {after}
    }} ORDER BY STR(?person) LIMIT {n} }}
  ?person rdfs:label ?name. FILTER(LANG(?name)="en")
  OPTIONAL {{ ?person wdt:P569 ?birth }}
  OPTIONAL {{ ?person wdt:P18 ?photo }}
  OPTIONAL {{ ?person wikibase:sitelinks ?links }}
}} ORDER BY STR(?person)
"""
        rows=request(query)
        if not rows: break
        ids_seen=set()
        for row in rows:
            uri=value(row,"person")
            ids_seen.add(uri)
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
        cursor=max(ids_seen)
        count+=len(ids_seen)
        print(role,count,"unique overall",len(people),flush=True)
        if len(ids_seen)<n: break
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
