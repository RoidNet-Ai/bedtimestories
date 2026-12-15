#!/usr/bin/env python3
"""Inspect or align RevenueCat for bedtimestories (proj887309d9).
Modes: inspect | apply. Apply: push store credentials from CI secrets
(flags only printed), create missing products both platforms (six:
weekly/monthly/yearly/yearly_discount subscriptions, lifetime and
lifetime_discount non-consumable), attach all to entitlement pro,
ensure offerings default (weekly/monthly/yearly/lifetime) and welcome
(yearly_discount/lifetime_discount) carry both platform products.
Play store_identifier is the full Play productId plus :basePlan for
subscriptions, matching Play and the paywall kindOf() parsing.
Never submits anything."""
import json,os,sys,urllib.error,urllib.request
API="https://api.revenuecat.com/v2"
PROJECT=os.environ.get("RC_PROJECT_ID","proj887309d9")
BUNDLE=os.environ.get("BUNDLE_ID","com.roidnet.bedtimestories")
PACKAGE=os.environ.get("PACKAGE_NAME","com.roidnet.bedtimestories")
MODE=sys.argv[1] if len(sys.argv)>1 else "inspect"
SUFFIXES=["pro_weekly","pro_monthly","pro_yearly","pro_yearly_discount","pro_lifetime","pro_lifetime_discount"]
TYPES={s:("non_consumable" if "lifetime" in s else "subscription") for s in SUFFIXES}
BASE_PLANS={"pro_weekly":"weekly","pro_monthly":"monthly","pro_yearly":"yearly","pro_yearly_discount":"yearly-discount"}
# Play rejects the long yearly-discount subscription id; Play uses
# pro_yrdisc, Apple pro_yearly_discount (billing.dart maps the alias).
PLAY_SUFFIX={"pro_yearly_discount":"pro_yrdisc"}
# Offering -> {suffix: package lookup}. Paywall merges current+welcome by
# product kind, so package lookups only need to be stable and unique.
OFFERINGS={"default":{"pro_weekly":"$rc_weekly","pro_monthly":"$rc_monthly","pro_yearly":"$rc_yearly","pro_lifetime":"$rc_lifetime"},
           "welcome":{"pro_yearly_discount":"pro_yearly_discount","pro_lifetime_discount":"pro_lifetime_discount"}}
FAILURES=[]
def call(method,path,body=None):
    url=path if path.startswith("http") else API+path
    data=json.dumps(body).encode() if body is not None else None
    req=urllib.request.Request(url,data=data,method=method,headers={"Authorization":"Bearer "+os.environ["REVENUECAT_DEV_KEY"],"Content-Type":"application/json","Accept":"application/json"})
    try:
        with urllib.request.urlopen(req,timeout=60) as resp:
            raw=resp.read().decode("utf-8","replace")
            return resp.status,(json.loads(raw) if raw else {})
    except urllib.error.HTTPError as e:
        raw=e.read().decode("utf-8","replace")
        try: parsed=json.loads(raw)
        except Exception: parsed={"raw":raw[:500]}
        return e.code,parsed
def list_all(path):
    items,url=[],path+("&" if "?" in path else "?")+"limit=100"
    while url:
        status,data=call("GET",url)
        if status>=300:
            print("GET",url,"->",status,json.dumps(data)[:500]); FAILURES.append(f"GET {path} {status}"); break
        items+=data.get("items",[])
        nxt=data.get("next_page"); url=("https://api.revenuecat.com"+nxt) if nxt else None
    return items
def flag_summary(app):
    out={}
    for section in ("app_store","play_store"):
        sub=app.get(section) or {}
        for k,v in sub.items():
            if k.endswith("_configured"): out[f"{section}.{k}"]=v
            if "vendor" in k: out[f"{section}.{k}_present"]=bool(v)
    return out
def state():
    apps=list_all(f"/projects/{PROJECT}/apps")
    products=list_all(f"/projects/{PROJECT}/products")
    entitlements=list_all(f"/projects/{PROJECT}/entitlements")
    offerings=list_all(f"/projects/{PROJECT}/offerings")
    app_type={a["id"]:a.get("type") for a in apps}
    prod_by_id={p["id"]:p for p in products}
    print("APPS")
    for a in apps:
        ident=((a.get("app_store") or {}).get("bundle_id") or (a.get("play_store") or {}).get("package_name") or "")
        print(" ",a["id"],a.get("type"),a.get("name"),ident,json.dumps(flag_summary(a)))
    print("PRODUCTS",len(products))
    for p in sorted(products,key=lambda x:(str(app_type.get(x.get("app_id"))),x.get("store_identifier",""))):
        print(" ",app_type.get(p.get("app_id")),p.get("store_identifier"),p.get("type"),p.get("state"),p["id"])
    print("ENTITLEMENTS")
    for e in entitlements:
        attached=list_all(f"/projects/{PROJECT}/entitlements/{e['id']}/products")
        ids=[x.get("id") or x.get("product_id") for x in attached]
        print(" ",e.get("lookup_key"),e["id"],"products:",sorted(f"{app_type.get(prod_by_id[i].get('app_id'))}:{prod_by_id[i].get('store_identifier')}" for i in ids if i in prod_by_id))
    print("OFFERINGS")
    offering_packages={}
    for o in offerings:
        pkgs=list_all(f"/projects/{PROJECT}/offerings/{o['id']}/packages")
        offering_packages[o.get("lookup_key")]=(o,pkgs)
        print(" ",o.get("lookup_key"),o["id"],"current=",o.get("is_current"))
        for pkg in pkgs:
            attached=list_all(f"/projects/{PROJECT}/packages/{pkg['id']}/products")
            desc=[]
            for x in attached:
                pid=(x.get("product_id") or x.get("id") or (x.get("product") or {}).get("id"))
                p=prod_by_id.get(pid,{})
                desc.append(f"{app_type.get(p.get('app_id'))}:{p.get('store_identifier')}[{x.get('eligibility_criteria')}]")
            print("    pkg",pkg.get("lookup_key"),pkg["id"],sorted(desc))
    return apps,products,entitlements,offerings,offering_packages
def normalize_pem(value):
    v=(value or "").strip().strip('"').strip("'").replace("\\n","\n").strip()
    if "BEGIN" not in v:
        body="".join(v.split()); lines=[body[i:i+64] for i in range(0,len(body),64)]
        v="-----BEGIN PRIVATE KEY-----\n"+"\n".join(lines)+"\n-----END PRIVATE KEY-----"
    return v+"\n"
def write(label,method,path,body):
    status,data=call(method,path,body)
    print(label,"->",status)
    if status>=300:
        print("  ERROR",json.dumps(data)[:600]); FAILURES.append(f"{label} {status}")
    return status,data
def suffix_of(store_id):
    if "pro_yrdisc" in store_id: return "pro_yearly_discount"
    for suf in SUFFIXES:
        if store_id==suf or store_id.endswith("."+suf) or store_id.startswith(suf+":") or ("."+suf+":") in store_id:
            return suf
    return None
def apply(apps,products,entitlements,offering_packages):
    ios=next((a for a in apps if a.get("type")=="app_store" and (a.get("app_store") or {}).get("bundle_id")==BUNDLE),None)
    play=next((a for a in apps if a.get("type")=="play_store" and (a.get("play_store") or {}).get("package_name")==PACKAGE),None)
    print("ios_app",ios and ios["id"],"play_app",play and play["id"])
    if not ios: FAILURES.append("ios app missing"); return
    present={k:bool(os.environ.get(k)) for k in ("ASC_KEY_P8","ASC_KEY_ID","ASC_ISSUER_ID","ASC_SUBSCRIPTION_KEY_P8","ASC_SUBSCRIPTION_KEY_ID","ASC_SUBSCRIPTION_ISSUER_ID","GOOGLE_PLAY_SERVICE_ACCOUNT_JSON","ASC_VENDOR_NUMBER","REVENUECAT_DEV_KEY")}
    print("secret presence (names only):",json.dumps(present))
    app_store={"bundle_id":BUNDLE}
    if present["ASC_KEY_P8"]:
        app_store["app_store_connect_api_key"]=normalize_pem(os.environ["ASC_KEY_P8"])
        app_store["app_store_connect_api_key_id"]=os.environ["ASC_KEY_ID"]
        app_store["app_store_connect_api_key_issuer"]=os.environ["ASC_ISSUER_ID"]
    if present["ASC_SUBSCRIPTION_KEY_P8"]:
        app_store["subscription_private_key"]=normalize_pem(os.environ["ASC_SUBSCRIPTION_KEY_P8"])
        app_store["subscription_key_id"]=os.environ["ASC_SUBSCRIPTION_KEY_ID"]
        app_store["subscription_key_issuer"]=os.environ["ASC_SUBSCRIPTION_ISSUER_ID"]
    app_store["app_store_connect_vendor_number"]=os.environ.get("ASC_VENDOR_NUMBER") or "91129713"
    write("update iOS app credentials","POST",f"/projects/{PROJECT}/apps/{ios['id']}",{"app_store":app_store})
    if play:
        pflags=flag_summary(play)
        if any(v for k,v in pflags.items() if "service_account" in k):
            print("Play service account already configured; not rewriting")
        elif present["GOOGLE_PLAY_SERVICE_ACCOUNT_JSON"]:
            write("update Play app service account","POST",f"/projects/{PROJECT}/apps/{play['id']}",{"play_store":{"package_name":PACKAGE,"play_service_account_credentials_json":os.environ["GOOGLE_PLAY_SERVICE_ACCOUNT_JSON"]}})
        else:
            print("Play SA missing and no JSON secret present"); FAILURES.append("play sa missing")
    else:
        print("Play app missing in RC project"); FAILURES.append("play app missing")
    # Products both platforms, exact store identifiers only. A product with
    # a near-miss identifier (bare suffix) is reported and left unattached;
    # the exact one is created so purchases resolve.
    wanted={}
    for suf in SUFFIXES:
        play_id=f"{PACKAGE}.{PLAY_SUFFIX.get(suf,suf)}" + (":"+BASE_PLANS[suf] if suf in BASE_PLANS else "")
        for app,store_id in ((ios,f"{BUNDLE}.{suf}"),(play,play_id)):
            if not app: continue
            existing=next((p for p in products if p.get("app_id")==app["id"] and p.get("store_identifier")==store_id),None)
            near=[p.get("store_identifier") for p in products if p.get("app_id")==app["id"] and suffix_of(p.get("store_identifier",""))==suf and p.get("store_identifier")!=store_id]
            if near: print("NEAR_MISS_ID",app.get("type"),suf,near,"wanted",store_id)
            if existing:
                wanted[(app["id"],suf)]=existing["id"]
                print("product exists",app.get("type"),existing.get("store_identifier"),existing["id"])
            else:
                status,data=write(f"create product {app.get('type')} {store_id}","POST",f"/projects/{PROJECT}/products",{"store_identifier":store_id,"app_id":app["id"],"type":TYPES[suf],"display_name":(PLAY_SUFFIX.get(suf,suf) if app is play else suf)})
                if status<300 and data.get("id"): wanted[(app["id"],suf)]=data["id"]
    pro=next((e for e in entitlements if e.get("lookup_key")=="pro"),None)
    if not pro:
        status,data=write("create entitlement pro","POST",f"/projects/{PROJECT}/entitlements",{"lookup_key":"pro","display_name":"Pro"})
        pro=data if status<300 else None
    if pro and wanted:
        write("attach products to entitlement pro","POST",f"/projects/{PROJECT}/entitlements/{pro['id']}/actions/attach_products",{"product_ids":sorted(set(wanted.values()))})
    # Detach wrong-id near-miss products (e.g. the long Play yearly-discount
    # id Play rejects) so only exact identifiers carry the entitlement.
    wanted_ids=set(wanted.values())
    wrong=[p for p in products if p["id"] not in wanted_ids and suffix_of(p.get("store_identifier",""))]
    if pro and wrong:
        print("WRONG_ID_PRODUCTS",[(p.get("store_identifier"),p["id"]) for p in wrong])
        write("detach wrong-id from entitlement pro","POST",f"/projects/{PROJECT}/entitlements/{pro['id']}/actions/detach_products",{"product_ids":[p["id"] for p in wrong]})
        for _off,_pkgs in offering_packages.values():
            for _pkg in _pkgs:
                _att=list_all(f"/projects/{PROJECT}/packages/{_pkg['id']}/products")
                _hit=[x for x in _att if ((x.get("product") or {}).get("id") or x.get("product_id") or x.get("id")) in [p["id"] for p in wrong]]
                if _hit:
                    write(f"detach wrong-id from pkg {_pkg.get('lookup_key')}","POST",f"/projects/{PROJECT}/packages/{_pkg['id']}/actions/detach_products",{"product_ids":[(x.get("product") or {}).get("id") or x.get("product_id") or x.get("id") for x in _hit]})
    for off_lookup,pkg_map in OFFERINGS.items():
        entry=offering_packages.get(off_lookup)
        if not entry:
            status,data=write(f"create offering {off_lookup}","POST",f"/projects/{PROJECT}/offerings",{"lookup_key":off_lookup,"display_name":off_lookup.capitalize(),"is_current":off_lookup=="default"})
            if status<300: entry=(data,[])
            else: continue
        offering,pkgs=entry
        by_lookup={p.get("lookup_key"):p for p in pkgs}
        for suf,lookup in pkg_map.items():
            pkg=by_lookup.get(lookup)
            if not pkg:
                status,data=write(f"create package {off_lookup}/{lookup}","POST",f"/projects/{PROJECT}/offerings/{offering['id']}/packages",{"lookup_key":lookup,"display_name":(PLAY_SUFFIX.get(suf,suf) if app is play else suf)})
                if status<300: pkg=data
            if not pkg: continue
            ids=[wanted[(a["id"],suf)] for a in (ios,play) if a and (a["id"],suf) in wanted]
            if ids:
                write(f"attach {suf} to pkg {off_lookup}/{lookup}","POST",f"/projects/{PROJECT}/packages/{pkg['id']}/actions/attach_products",{"products":[{"product_id":i,"eligibility_criteria":"all"} for i in ids]})
def main():
    if not os.environ.get("REVENUECAT_DEV_KEY"):
        print("REVENUECAT_DEV_KEY secret is empty/missing (org secret not reaching repo?)"); return 1
    print(f"mode={MODE} project={PROJECT}")
    st,data=call("GET","/projects?limit=100")
    print("KEY_PROJECTS",st,[(p.get("id"),p.get("name")) for p in data.get("items",[])] if st<300 else json.dumps(data)[:500])
    print("== BEFORE ==")
    apps,products,entitlements,offerings,offering_packages=state()
    if MODE=="apply":
        print("== APPLY =="); apply(apps,products,entitlements,offering_packages)
        print("== AFTER =="); state()
    if FAILURES:
        print("FAILURES:",FAILURES); return 1
    print("OK"); return 0
if __name__=="__main__": sys.exit(main())
