"""Source-derived model, not execution of Roblox Luau. Run: python qa/economy_test.py"""
import unittest
PRICES=(10,15,22,30)
def reward(price,level=1,furniture=False,bard=False):
    return price*level+3*furniture+5*bard
def inventory(stock,carry,reserved,prepared):
    return stock+carry+reserved+prepared
def restock(stock,carry,reserved,prepared,gold,cash,matching_staff_order=False):
    n=inventory(stock,carry,reserved,prepared)
    if gold>=5 and n<=48: return stock+12,gold-5
    if stock==carry==reserved==0 and gold+cash<5 and not matching_staff_order and n<60:
        return min(3,60-n),gold
    return stock,gold
class Economy(unittest.TestCase):
    def test_rewards(self):
        self.assertEqual([reward(p,5,True,True) for p in PRICES],[58,83,118,158])
    def test_storage(self):
        for stock in range(61):
            for carry in range(2):
                for reserved in range(2):
                    for prepared in range(5):
                        n=inventory(stock,carry,reserved,prepared)
                        if n>60: continue
                        s,g=restock(stock,carry,reserved,prepared,5,0)
                        self.assertLessEqual(inventory(s,carry,reserved,prepared),60)
                        self.assertEqual(g,0 if n<=48 else 5)
    def test_emergency(self):
        self.assertEqual(restock(0,0,0,0,0,0),(3,0))
        self.assertEqual(restock(0,0,0,1,0,0,True),(0,0))
        self.assertEqual(restock(0,0,0,0,0,5),(0,0))
    def test_conservation(self):
        for stock in range(1,61):
            self.assertEqual(inventory(stock-1,0,1,0),stock)
            self.assertEqual(inventory(stock-1,1,0,0),stock)
            self.assertEqual(inventory(stock,0,0,0),stock)
            self.assertEqual(inventory(stock-1,0,0,1),stock)
            self.assertEqual(inventory(stock-1,0,0,0),stock-1)
    def test_progression(self):
        for price in PRICES:
            gold,stock,level,served=0,12,1,0
            while level<5:
                if not stock:
                    stock,gold=restock(stock,0,0,0,gold,0)
                self.assertGreater(stock,0)
                stock-=1
                gold+=reward(price,level)
                served+=1
                if gold>=30*level:
                    gold-=30*level
                    level+=1
                self.assertLess(served,100)
            print(f"price={price}: level 5 after {served} idealized sales")
if __name__=="__main__": unittest.main()
