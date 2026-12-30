"""Offline evaluation of property-agent traces and held-out CV predictions.
Run on authorized sanitized exports; no records, addresses or raw traces are output.
"""
import argparse
import json
from pathlib import Path
import numpy as np
import pandas as pd
from sklearn.metrics import precision_score, recall_score, f1_score, average_precision_score


def latency(values):
    v=np.asarray(values,float)
    if not len(v) or not np.isfinite(v).all() or (v<0).any(): raise ValueError("Invalid latency")
    return {"mean_ms":float(v.mean()),"p50_ms":float(np.median(v)),"p95_ms":float(np.percentile(v,95))}


def agent_eval(rows):
    if not rows or len({r["id"] for r in rows})!=len(rows): raise ValueError("Missing or duplicate trace ids")
    n_fields=matches=success=tool_ok=0
    before=[];after=[]
    for r in rows:
        expected,actual=r["expected_fields"],r["actual_fields"]
        if not isinstance(expected,dict) or not expected or not isinstance(actual,dict): raise ValueError("Expected nonempty gold field map")
        # Strict type-and-value match; a missing field is never silently removed.
        equal=lambda k: k in actual and type(actual[k]) is type(expected[k]) and actual[k]==expected[k]
        fields=sum(equal(k) for k in expected)
        n_fields+=len(expected); matches+=fields
        # Compare exact ordered tool sequences, including no-tool requests.
        for key in ("expected_tools","actual_tools"):
            if not isinstance(r[key],list) or not all(isinstance(t,str) for t in r[key]): raise ValueError("Tool sequences must be lists of names")
        tools=r["expected_tools"]==r["actual_tools"]
        tool_ok+=tools
        success+=(fields==len(expected) and tools and set(actual)==set(expected))
        if ("before_ms" in r)!=("after_ms" in r): raise ValueError("Latency requires pairs")
        if "before_ms" in r: before.append(r["before_ms"]); after.append(r["after_ms"])
    result={"traces":len(rows),"fields":n_fields,"exact_fields":matches,"field_exact_match":matches/n_fields,
            "tool_sequence_exact_match":tool_ok/len(rows),"full_task_success":success/len(rows)}
    if before:
        result["paired_latency"]={"n":len(before),"before":latency(before),"after":latency(after),
                                  "mean_saved_ms":float(np.mean(np.array(before)-np.array(after)))}
    else: result["paired_latency"]=None
    return result


MODELS=("baseline","resnet50","clip")


def validate_cv(d):
    need={"image_id","property_id","label",*("score_"+m for m in MODELS)}
    if not need.issubset(d) or d.empty: raise ValueError("Missing required CV columns")
    if d[["image_id","property_id"]].isna().any().any() or d.image_id.duplicated().any(): raise ValueError("Missing or duplicate IDs")
    if set(d.label)!={0,1}: raise ValueError("Both classes required")
    for m in MODELS:
        p=d["score_"+m].to_numpy(float)
        if not np.isfinite(p).all() or ((p<0)|(p>1)).any(): raise ValueError("Invalid probabilities")


def cv_eval(dev,test):
    validate_cv(dev);validate_cv(test)
    if set(dev.property_id)&set(test.property_id) or set(dev.image_id)&set(test.image_id): raise ValueError("Property or image leakage between dev/test")
    result={"validation_images":len(dev),"test_images":len(test),"test_properties":int(test.property_id.nunique()),"positive_class":1,
            "cutoff_selection":"maximum validation F1 on fixed grid; tie favors higher cutoff","models":{}}
    for m in MODELS:
        pdv=dev["score_"+m]; pt=test["score_"+m]
        t=max(np.linspace(0,1,101),key=lambda q:(f1_score(dev.label,pdv>=q,zero_division=0),q))
        pred=pt>=t
        result["models"][m]={"threshold":float(t),"precision":float(precision_score(test.label,pred,zero_division=0)),
                            "recall":float(recall_score(test.label,pred,zero_division=0)),"f1":float(f1_score(test.label,pred,zero_division=0)),
                            "average_precision":float(average_precision_score(test.label,pt)),
                            "screened_share":float(pred.mean())}
        key="latency_ms_"+m
        if key in test:
            result["models"][m]["latency"]=latency(test[key])
    return result


def main():
    p=argparse.ArgumentParser(description=__doc__)
    sub=p.add_subparsers(dest="kind",required=True)
    a=sub.add_parser("agent");a.add_argument("--traces",type=Path,required=True);a.add_argument("--out",type=Path,required=True)
    c=sub.add_parser("vision");c.add_argument("--dev",type=Path,required=True);c.add_argument("--test",type=Path,required=True);c.add_argument("--out",type=Path,required=True)
    a=p.parse_args()
    if a.kind=="agent": res=agent_eval([json.loads(l) for l in a.traces.read_text().splitlines() if l.strip()])
    else: res=cv_eval(pd.read_csv(a.dev),pd.read_csv(a.test))
    a.out.parent.mkdir(parents=True,exist_ok=True)
    a.out.write_text(json.dumps(res,indent=2,allow_nan=False)+"\n")
    print(json.dumps(res,indent=2))
if __name__=="__main__": main()
