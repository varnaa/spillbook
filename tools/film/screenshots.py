"""The pages shown in the still pictures."""
import json
O=[]
def op(o,**k): O.append(dict(op=o,**k))
T=[("Green Terminal","Laundry, day three","The washing machine has been finished since Tuesday. I know this because I keep walking past it, nodding, and calling that progress.\n\nToday I moved one sock. It counts."),
("Amber Terminal","Things I looked up instead","How deep is the sea. Why is it called a lighthouse if it weighs so much. Can a pigeon recognise a face.\n\nIt can. It remembers for years. I have been polite to pigeons all afternoon."),
("Moonlight","2:14 a.m.","Everyone else is asleep and my head has opened a second window.\n\nThe ship in my story has no captain. That was the problem all along. The crew has been pretending since chapter two."),
("Ivory Paper","The good kitchen table","My grandmother kept a drawer for string, and inside it a smaller box marked string, too short to use.\n\nI have been thinking about that label all week. She kept it anyway."),
("Vintage Ribbon","Letter to the upstairs piano","Dear neighbour, you have played the same eight bars since March and I have started to need them.\n\nLast night you got the ending right. I clapped, very quietly, with a tea towel."),
("Blue Carbon","Field notes, bus 14","Man with a cake on his lap, holding it like a sleeping cat. Two girls sharing one glove each.\n\nThe driver waited for someone who was still half a street away. Nobody complained."),
("Rose Letter","What I meant to say","I was not angry about the cup. I was tired, and the cup was nearest.\n\nI have glued the handle back on. It leans a little now, as if it is listening."),
("Midnight Press","Chapter Four","The lighthouse keeper wound the clock at nine, though there had been nobody to be on time for since the ferry stopped.\n\nAt ten past, somebody knocked.")]
op("scale",v=2.0); op("win",w=1000.,h=560.); op("center",on=False)
def slug(s): return s.lower().replace(' ','-')
for th,ti,tx in T:
    op("theme",s=th); op("size",v=30); op("new",s=ti); op("focus",s="body"); op("text",s=tx); op("end"); op("snap",s="theme-%s.png"%slug(th))
op("win",w=1080.,h=640.)
# hero terminal
op("theme",s="Green Terminal"); op("size",v=36); op("new",s="A glass of water"); op("focus",s="body")
op("text",s="I went downstairs for a glass of water and came back with a plan to move to Lisbon.\n\nI do not speak Portuguese. I have a rucksack and a very goo"); op("snap",s="hero-terminal.png")
op("center",on=False); op("theme",s="Midnight Press"); op("size",v=30); op("new",s="Chapter One"); op("focus",s="body")
op("text",s="The house at the end of the pier had been for sale so long that the gulls had begun to treat the sign as furniture.\n\nMara read the price twice. Then she counted what was in her coat pocket, and laughed, and knocked anyway.")
op("caret",s="The house"); op("style",k="chapter",s="Victorian"); op("initial"); op("style",k="illumination",s="Gold"); op("end"); op("snap",s="hero-midnight.png")
op("theme",s="Ivory Paper"); op("size",v=29); op("new",s="Second draft"); op("focus",s="body")
op("text",s="The best line is buried in paragraph three. Start there.\n\nCut the weather. Nobody needs it. Let the brother arrive first and say nothing for a whole page.\n\nAsk Nadia whether the train really stops there at night.")
for s,c in [("Start there.",0xFFCA46),("Cut the weather.",0xF38FBA),("Let the brother arrive",0x83C798),("whether the train really stops there at night",0x56C8DB)]:
    op("select",s=s); op("mark",v=c)
op("end"); op("header",on=False); op("snap",s="hero-highlights.png")
op("theme",s="Rose Letter"); op("size",v=30); op("new",s="Small Hours"); op("focus",s="body")
op("text",s="The kettle has gone quiet.\nThe street has put its lamps to bed.\nI write one word, and then the next,\nand lose the noise inside my head.\n\nIris Vale")
op("caret",s="Iris"); op("style",k="signature",s="Cursive Paragraph"); op("style",k="poetry",s="Centered"); op("style",k="divider",s="Fleuron"); op("end"); op("snap",s="hero-poem.png")
op("win",w=1080.,h=664.); op("center",on=False); op("theme",s="Moonlight"); op("size",v=21); op("new",s="The Night Market"); op("focus",s="body")
op("text",s="The market only opened when the power went out. That was the first rule, and nobody could say who had made it.\n\nBy the time Tomas found the street, the candles were already lit. A woman was selling umbrellas that remembered the rain. A boy had a tray of keys and would not say what they opened.\n\nHe had come for one thing. He had written it on his hand so that he would not get distracted, and then he had washed his hands.\n\nSo he walked slowly and let the stalls remind him. Not the maps. Not the jar of borrowed voices. Not the clock that ran on gossip, although he stood in front of it for a long time.\n\nAt the last table an old man looked up from his soup. You are late, he said, and pushed a small paper parcel across the cloth. She said you would forget, so she paid for it twice.\n\nTomas turned it over. It was addressed in his own handwriting, and the ink was still")
op("caret",s="Not the maps.",end=1); op("scrolltop",v=0.); op("snap",s="hero-long.png")
json.dump(O,open('shots.json','w'))
