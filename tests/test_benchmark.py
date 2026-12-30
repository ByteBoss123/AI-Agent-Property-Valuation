import sys
import unittest
from pathlib import Path
import pandas as pd
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"evaluation"))
from benchmark import agent_eval,cv_eval
def trace():
    return {"id":"fictional", "expected_fields":{"a":1,"b":2},"actual_fields":{"a":1},
            "expected_tools":["lookup"],"actual_tools":["lookup"],"before_ms":100,"after_ms":40}
def frame(prefix):
    return pd.DataFrame({"image_id":[prefix+"1",prefix+"2"],"property_id":[prefix+"P1",prefix+"P2"],
                         "label":[0,1],"score_baseline":[.1,.9],"score_resnet50":[.2,.8],"score_clip":[.3,.7]})
class Tests(unittest.TestCase):
    def test_missing_field(self):
        r=agent_eval([trace()])
        self.assertEqual(r["field_exact_match"],.5)
        self.assertEqual(r["full_task_success"],0)
        self.assertEqual(r["paired_latency"]["mean_saved_ms"],60)
    def test_wrong_tool(self):
        t=trace();t["actual_fields"]=t["expected_fields"];t["actual_tools"]=["wrong"]
        self.assertEqual(agent_eval([t])["full_task_success"],0)
    def test_leakage(self):
        with self.assertRaises(ValueError): cv_eval(frame("a"),frame("a"))
    def test_cv(self):
        r=cv_eval(frame("a"),frame("b"))
        self.assertEqual(r["models"]["resnet50"]["f1"],1)
    def test_missing_latency_pair(self):
        t=trace();del t["after_ms"]
        with self.assertRaises(ValueError): agent_eval([t])
if __name__=="__main__": unittest.main()
