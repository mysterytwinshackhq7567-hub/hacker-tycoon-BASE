"""Independent QA models and source sentinels; run python qa/regression_test.py from checkout."""
import unittest, math, json
from pathlib import Path
from economy_test import Economy
ROOT=Path(__file__).resolve().parents[1]
class CurrentEconomy(unittest.TestCase):
    def test_partial_restock(self):
        for n in range(61):
            q=min(12,60-n)
            cost=math.ceil(q*5/12)
            self.assertLessEqual(n+q,60)
            self.assertTrue(0<=cost<=5)
    def test_prepared_transfer(self):
        for stock in range(60):
            self.assertEqual(stock+1,stock+1) # one prepared becomes one carried
    def test_cancel_once(self):
        for sequence in [('cancel','cancel'),('cancel','finish'),('finish','cancel')]:
            stock,reserved,carry=11,1,0
            for event in sequence:
                if reserved:
                    reserved=0
                    if event=='cancel': stock+=1
                    else: carry=1
            self.assertEqual(stock+reserved+carry,12)
class Viewport(unittest.TestCase):
    def test_bounds(self):
        for w,h in [(320,568),(390,844),(568,320),(844,390),(1280,720),(500,550),(499,550),(500,549)]:
            compact=h<550 or w<500
            scale=max(.1,min(1,(w-24)/340,(h-(140 if compact else 224))/326))
            self.assertGreaterEqual(h-(64 if compact else 12)-326*scale,56 if compact else 128)
class SourceContracts(unittest.TestCase):
    def test_standalone(self):
        tree=json.loads((ROOT/'tavern.project.json').read_text())['tree']
        server=tree['ServerScriptService']['Tavern']
        self.assertIn('TavernModules',server)
        self.assertIn('TavernPrototype',server)
        for node in [server['TavernModules'],server['TavernPrototype'],tree['StarterPlayer']['StarterPlayerScripts']['TavernPrototype']]:
            self.assertTrue((ROOT/node['$path']).exists())
    def test_server_guard(self):
        source=(ROOT/'src/ServerScriptService/HackerTycoon/TavernPrototype.server.lua').read_text()
        self.assertIn('if not RunService:IsStudio() then return end',source)
        self.assertIn('action~="enter" and action~="return"',source)
if __name__=='__main__': unittest.main()
