/* Sample world for the wireframe. All names and lines are invented for Bootleg City. */
const P=2.9; // one block (two lots) plus the road beside it

/* ---- what men do, and what money does ---- */
const ACT={
 extort:   {n:'Extort',i:'extort',who:'men',heat:1,on:['none','hold'],skill:'talk',base:88,tip:'Ask for a weekly cut. Pick as many as you like: every two shops cost one action.'},
 intimidate:{n:'Intimidate',i:'intimidate',who:'men',heat:2,on:['none','hold','pays'],skill:'talk',base:92,tip:'Threats, no fists. Wears down their nerve.'},
 assault:  {n:'Assault',i:'assault',who:'men',heat:5,on:['none','hold'],skill:'muscle',base:84,tip:'Rough up the owner. By day the whole block hears of it.'},
 trash:    {n:'Trash',i:'crate',who:'men',heat:8,on:['none','hold','rival'],skill:'muscle',base:80,tip:'Wreck the place. Takings halve for three weeks.'},
 torch:    {n:'Torch',i:'torch',who:'men',heat:14,on:['none','hold','rival'],skill:'nerve',base:72,tip:'Burn it down. The lot sits empty for a month.'},
 raid:     {n:'Raid',i:'safe',who:'men',heat:9,on:['none','hold','pays','rival'],skill:'nerve',base:76,tip:'Rob the till. Quick cash, and people remember.'},
 kill:     {n:'Kill',i:'attack',who:'men',heat:20,on:['none','hold','rival'],skill:'nerve',base:58,tip:'Murder the owner. Somebody more frightened takes over.'},
 attack:   {n:'Attack',i:'rivals',who:'men',heat:16,on:['rival'],skill:'muscle',base:52,tip:'Hit a rival front and take it.'},
 takeover: {n:'Take over',i:'flag',who:'men',heat:10,on:['pays','hold'],skill:'muscle',base:64,tip:'Squeeze the owner out over three weeks.'},
 scout:    {n:'Scout',i:'news',who:'men',heat:1,on:['none','hold','rival'],skill:'talk',base:94,tip:'Watch it for a week. Better odds on everything that follows.'},
 fortify:  {n:'Fortify',i:'fortify',who:'men',heat:0,on:['own'],skill:'muscle',base:100,tip:'Sandbags in the window and a rifle upstairs.'},
 patrol:   {n:'Patrol',i:'territory',who:'men',heat:1,on:['pays','own'],skill:'muscle',base:100,tip:'Walk the streets around it. Rivals think twice.'},
 buy:      {n:'Buy',i:'business',who:'money',heat:0,cash:600,on:['none','pays','hold'],base:100,tip:'Buy the place, fair and square. It becomes a front.'},
 racket:   {n:'Open racket',i:'crate',who:'money',heat:2,cash:250,on:['own'],base:100,tip:'Put something illegal in the back room.'},
 upgrade:  {n:'Upgrade',i:'upgrade',who:'money',heat:0,cash:300,on:['own'],base:100,tip:'A better fit-out. A quarter more in takings, for good.'},
 donate:   {n:'Donate',i:'cash',who:'money',heat:-2,cash:300,on:['church','park'],base:100,tip:'Money on the street buys goodwill.'},
 bribe:    {n:'Bribe police',i:'bribe',who:'money',heat:-20,cash:500,on:['police'],base:100,tip:'One envelope. Heat drops at once.'}
};

/* ---- the outfit: 17 gangsters, 3 cars, 20 actions ---- */
const person=(id,n,f,o)=>({id,n,f,...o});
const PEOPLE={};
const add=(...a)=>{const p=person(...a);PEOPLE[p.id]=p;return p};
add('boss','Francie Hulahan','gangster-3-light',{age:29,role:'Boss',bio:'Off the boat in January with one suitcase. He changes the subject when anyone asks why he left Dublin.',at:'mine',muscle:6,talk:8,nerve:9,links:[['seanie','Brother']],past:['Week 1: landed at the docks','Week 6: opened the still at Dolan\'s']});
add('seanie','Seanie Hulahan','young-man-1-light',{age:24,role:'Captain',crew:'a',bio:'Your younger brother. Three years ahead of you in this city and never lets you forget it. Can talk a barman out of his own till.',at:'mine',muscle:5,talk:9,nerve:6,wage:60,gear:'Revolver',links:[['boss','Brother']],past:['Week 3: talked round four shops in one night','Week 11: got lippy with an Alto man']});
add('mossy','Mossy Tighe','workman-1-light',{age:38,role:'Captain',crew:'b',bio:'Hauled crates for twenty years. Says very little and is asked very little.',at:'mine',muscle:9,talk:3,nerve:7,wage:70,gear:'Sawn-off shotgun',past:['Week 9: held the still against three men','Week 16: broke a wrist, not his own']});
add('nell','Nell Carmody','woman-2-light',{age:31,role:'Captain',crew:'c',bio:'Kept the books at a shipping office until the books got interesting. Notices everything.',at:'mine',muscle:3,talk:8,nerve:8,wage:75,gear:'Pocket pistol',past:['Week 12: found the Alto counting room','Week 18: walked out of a raid with the ledger']});
const HANDS=[
 ['a','Dinny Fay','gangster-2-light',22,6,5,5],['a','Christy Moran','workman-4-light',34,7,4,5],['a','Lorcan Daly','gangster-6-light',41,5,7,6],['a','Peadar Nunn','workman-5-light',45,8,2,6],['a','Batty Quill','gangster-1-light',27,4,6,8],['a','Kit Fennelly','young-man-1-light',19,3,7,4],
 ['b','Gus Haverty','workman-3-light',36,9,2,5],['b','Art Shanley','workman-2-light',44,8,3,6],['b','Josiah Reed','gangster-7-dark',33,7,6,8],['b','Tom Bracken','gangster-5-light',39,6,5,7],['b','Mick Loughrey','older-man-1-light',58,5,6,9],
 ['c','Walter Pym','businessman-2-light',47,2,9,5],['c','Eli Marsh','workman-6-dark',30,6,6,7],['c','Con Tierney','gangster-4-light',50,5,8,6]];
HANDS.forEach(([c,n,f,age,m,t,v],i)=>add('g'+i,n,f,{age,role:'Gangster',crew:c,at:'mine',muscle:m,talk:t,nerve:v,wage:30+m*2,gear:m>7?'Brass knuckles':v>7?'Revolver':'Bare hands',bio:['Never late, never early.','Sends half his wages to his mother.','Laughs at the wrong moments.','Knows every back door on the quarter.','Owes money to a bookie he won\'t name.','Sings when he thinks nobody is listening.'][i%6],past:['Week '+(3+i)+': joined the outfit']}));
const CREWS={
 a:{id:'a',cap:'seanie',n:'Seanie\'s crew',key:'talk',cars:1,car:'Used jalopy',about:'The talkers. Best at bringing shops in without breaking anything.'},
 b:{id:'b',cap:'mossy',n:'Mossy\'s crew',key:'muscle',cars:1,car:'Delivery truck',about:'The heavy end. Send them when asking nicely has stopped working.'},
 c:{id:'c',cap:'nell',n:'Nell\'s crew',key:'nerve',cars:1,car:'Touring sedan',about:'Eyes and steady hands. Small, careful, and good after dark.'}
};
const crewMen=c=>Object.values(PEOPLE).filter(p=>p.crew===c);
const crewMax=c=>crewMen(c).length+CREWS[c].cars;

/* ---- townspeople ---- */
add('coyle','Sergeant Ned Coyle','police-1-light',{age:49,role:'Police sergeant',at:'wary',bio:'Walks the Irish quarter beat. Honest about being dishonest.',links:[],past:['Week 7: came by the still, stayed for a glass']});
add('obrien','Father O\'Brien','priest-1-light',{age:55,role:'Parish priest',at:'warm',bio:'Knows whose money mended the school windows and has chosen to say thank you.',past:['Week 7: thanked you from the pulpit, without a name']});
add('salvo','Salvatore Alto','gangster-8-olive',{age:46,role:'Rival boss',at:'cold',bio:'Runs Little Italy from a restaurant he never pays in. Thinks the quarter is his by courtesy.',past:['Week 15: asked for thirty per cent']});
add('stranger','Mr. Hale','older-man-3-light',{age:52,role:'Lodger',at:'cold',bio:'Says he sells insurance. Has asked three barmen about men off the January boats.',past:['Week 17: took a room, paid a month ahead']});

/* ---- key places, by lot. st: own | pays | hold (refusing) | none | rival | church | park | police ---- */
const T={ // sprite -> [kind, weekly takings, advert lines]
 'bar':['Bar',350,['Minerals, milk and orange juice. Nothing stronger, officer.','Good company from noon. Singing by arrangement.']],
 'cafe':['Cafe',250,['Coffee, pie and a window seat.','Open before the first tram.']],
 'deli':['Deli',280,['Cured meats, pickles by the barrel.','Sandwiches a working man can\'t finish.']],
 'grocery':['Grocer',300,['Fresh eggs daily. Credit to known faces.','Tea, flour, sugar. A great deal of sugar.']],
 'nightclub':['Nightclub',600,['Dancing nightly. Evening dress preferred.','A ten-piece band and no questions.']],
 'pool-hall':['Pool hall',300,['Twelve tables. No spitting.','Gentlemen\'s billiards, day and night.']],
 'restaurant':['Restaurant',400,['Family tables. Sunday roast a speciality.','Private room upstairs for occasions.']],
 'auto-repair':['Garage',350,['Any make mended. Repainting while you wait.','Tyres, springs, discretion.']],
 'barbershop':['Barber',150,['Hot towels. Cold opinions.','Shave and a haircut, no waiting.']],
 'beauty-salon':['Salon',200,['Bobs, waves and all the news.','The modern cut, modestly priced.']],
 'boxing-gym':['Gym',300,['Learn the noble art. Bring your own gloves.','Bouts on the last Friday.']],
 'tattoo-parlour':['Tattoo parlour',180,['Anchors, hearts, names removed.','Sailors welcome.']],
 'wholesale-warehouse':['Warehouse',500,['Dry storage by the week.','Goods in, goods out, nobody\'s business.']],
 'warehouse-yard':['Warehouse',500,['Freight held and forwarded.','Yard space to let.']],
 'corner-shop-awnings':['Corner shop',300,['Penny sweets and paraffin.','If we haven\'t got it, you don\'t need it.']],
 'corner-tobacco-water-tower':['Tobacconist',260,['Cigars, papers, racing tips.','Fine leaf from three continents.']],
 'ornate-shopfront':['Tailor',240,['Suits cut to flatter and conceal.','Alterations by Friday.']],
 'real-estate-office':['Estate agent',400,['Rooms, flats and whole buildings.','Your landlord\'s landlord.']],
 'speakeasy-corner':['Restaurant',420,['Ask for the back room.','Supper until late.']],
 'bank':['Bank',900,['Deposits guarded day and night.']],'holding-tower':['Holding company',700,['By appointment only.']],
 'property-investments':['Property firm',600,['Sound investments since 1884.']]
};
const HOMES=['tenement-fire-escapes','apartment-water-tower','brownstone-pair','tenement-washing-lines','tenement-green-awning','walkup-fire-escape','walkup-stoop'];
const DIST={irish:{n:'Irish quarter',at:[2,3]},italy:{n:'Little Italy',at:[.5,.5]},down:{n:'Downtown',at:[3.6,.4]},docks:{n:'The docks',at:[0,3.5]},polish:{n:'Polish streets',at:[4,3]}};
const distOf=(x,y)=>x<=1&&y<=1?'italy':x>=3&&y<=1?'down':x===0&&y>=2?'docks':x===4?'polish':'irish';
const BIG={'1,2':['church','St. Brendan\'s','church','obrien'],'3,1':['park-fountain','Fountain Square','park',null],'4,4':['park-bandstand','Bandstand Green','park',null]};
const KEY={ // block x,y,lot -> sprite, name, state, resistance, extras
 '2,2,0':['gang-hq-social-club','The Hulahan Social Club','own',0,{hq:1,kind:'Headquarters',take:200,ow:'boss',ad:['Members only. Cards on Thursdays.'],fort:1}],
 '2,2,1':['bar','Rafferty\'s Bar','pays',22,{ow:['Malachy Rafferty','older-man-2-light',61,'wary','Rough as a dock rope. Paid up in week 4 and still grumbles about it.']}],
 '2,2,2':['grocery','Dolan\'s Grocery','own',0,{racket:'Moonshine still',take:320,ow:['Bridie Dolan','older-woman-1-light',57,'warm','Sold you the shop and stayed to run it. Never goes in the back.']}],
 '2,2,3':['barbershop','Keogh\'s Barbers','pays',15,{ow:['Fintan Keogh','workman-5-light',42,'warm','Hears every secret on the quarter and shares about half.']}],
 '2,3,0':['cafe','The Copper Kettle','pays',30,{ow:['Rose Tully','woman-1-light',28,'warm','Opened with her late father\'s insurance.']}],
 '2,3,1':['corner-tobacco-water-tower','Hanratty Tobacco','hold',62,{ow:['Aloysius Hanratty','older-man-4-light',66,'cold','Told your last man to mind his manners and close the door.']}],
 '2,3,3':['restaurant','The Shannon Rooms','own',0,{racket:'Speakeasy',take:410,ow:['Delia Prunty','woman-evening-1-light',35,'warm','Manages the front and the back and the difference between them.']}],
 '3,2,0':['boxing-gym','Slattery\'s Gym','hold',74,{ow:['Bull Slattery','workman-3-light',44,'cold','Fought eleven pro bouts and would welcome a twelfth.']}],
 '3,2,1':['pool-hall','Lucky Eight Billiards','none',40,{ow:['Harry Voss','gangster-4-light',48,'wary','Pays nobody yet, and knows it can\'t last.']}],
 '3,2,3':['corner-flats','Mrs. Garvey\'s Rooming House','none',35,{spr:'tenement-washing-lines',kind:'Rooming house',take:120,ad:['Clean rooms, quiet lodgers.'],ow:['Honor Garvey','older-woman-4-light',63,'wary','Rents by the month. Has one lodger she\'d rather not talk about.'],lodger:'stranger'}],
 '0,1,0':['speakeasy-corner','Trattoria Alto','rival',80,{ow:'salvo'}],
 '4,1,0':['financial-services','18th Precinct','police',0,{kind:'Police station',take:0,ow:'coyle',ad:['Ring the bell and wait.']}],
 '3,0,0':['bank','Merchants\' Bank','none',95,{}],'4,0,0':['holding-tower','Colfax Holdings','none',90,{}],'4,0,3':['property-investments','Beaumont Property','none',90,{}]
};
const STREET={irish:['bar','cafe','deli','corner-shop-awnings','ornate-shopfront','grocery','beauty-salon','barbershop'],italy:['restaurant','deli','barbershop','cafe','pool-hall','ornate-shopfront'],down:['holding-tower','property-investments','real-estate-office','restaurant','nightclub'],docks:['wholesale-warehouse','warehouse-yard','bar','tattoo-parlour','auto-repair'],polish:['grocery','auto-repair','deli','boxing-gym','corner-shop-awnings']};
const SUR={irish:['Behan','Coffey','Lacey','Mulqueen','Naughton','Scully','Twomey','Whelan','Hession','Garrity','Furlong','Crotty','Sheeran'],italy:['Bellandi','Corsaro','Ferrante','Marchetti','Pavone','Rinaldi','Tedesco','Vitale'],down:['Ashworth','Colfax','Pemberton','Whitlock','Loomis','Sterrett'],docks:['Brandt','Olsen','Kruger','Hollis','Pike','Teague'],polish:['Baran','Dudek','Kosik','Nowicki','Sobol','Wrona']};
const FIRST={irish:['Eoin','Maura','Declan','Nora','Colm','Una','Barney','Teresa'],italy:['Carlo','Lucia','Enzo','Rosa','Pietro','Gina'],down:['Edwin','Clara','Howard','Louise'],docks:['Emil','Greta','Sam','Ida'],polish:['Jan','Halina','Piotr','Zofia']};
const FACES={m:['workman-2-light','businessman-1-light','older-man-1-light','workman-4-light','older-man-3-light','businessman-2-light'],w:['woman-1-light','older-woman-2-light','woman-2-light','older-woman-1-light'],mo:['older-man-5-olive','workman-7-olive','gangster-9-olive'],wo:['woman-4-olive','older-woman-5-olive']};
const WOMEN='Maura Nora Una Teresa Lucia Rosa Gina Clara Louise Greta Ida Halina Zofia'.split(' ');
const BIOS=['Came over with one trunk and a cousin\'s address.','Opened the year the tram line reached the corner.','Has never missed a Sunday or a payment.','Two sons, neither of them interested in the shop.','Keeps a cricket bat under the counter for reasons of sport.','Saves string, coins and grudges.'];

/* ---- lines people say ---- */
const SAY={
 sel:{mine:['Ready, boss.','What do you need, chief?','Say the word.','I was hoping you\'d ask.'],warm:['Good to see you. Sit, sit.','Anything you need, you know that.','You\'re always welcome here.'],wary:['We\'re square this week, aren\'t we?','I don\'t want any bother.','What is it now?'],cold:['You\'ve some neck coming in here.','We\'re closed. To you, anyway.','Say your piece and go.']},
 ok:['On it.','I\'ll get it done.','Consider it done, boss.','Easy money.','Leave it with me.'],
 bosscash:['Money talks. Let it.','Cheaper than a funeral.','Call it an investment.'],
 out:{
  extort:[['They came round nicely.','Another one on the book.'],['Fine. Ten per cent. God forgive you.','Take it, take it. Just leave the window.'],['He told us where to put it.'],['You\'ll not get a penny out of me!']],
  intimidate:[['He\'s thinking it over. Hard.'],['No need for that. I hear you.'],['He laughed. I didn\'t like it.'],['I\'ve been threatened by better.']],
  assault:[['He\'ll remember us.'],['Stop, stop! All right!'],['He hits harder than he looks.'],['Come back when you\'ve learned how!']],
  trash:[['Mind the glass on your way out.'],['Twenty years I built this up!'],['Whole street came out. We ran.'],['The neighbours saw your faces!']],
  torch:[['The boss sent this.'],['Fire! Somebody, fire!'],['Bottle went out. Let\'s get out of here!'],['Get the water! We caught it!']],
  raid:[['Lovely and heavy, that bag.'],['That\'s the whole week\'s money!'],['Till was empty. Somebody talked.'],['I moved it this morning, lads.']],
  kill:[['It\'s finished. Don\'t ask.'],['The place has gone very quiet.'],['He got out the back.'],['I know who sent you!']],
  attack:[['It\'s ours. Get a new lock.'],['Alto will hear about this.'],['Too many of them. We pulled out.'],['Tell Francie he\'s a long way from home.']],
  takeover:[['One week down. He\'s sweating.'],['I\'ll not sign. I\'ll not.'],['He\'s dug in. We\'ll need longer.'],['Over my dead body.']],
  scout:[['Got his whole week written down.'],['Was somebody at the window?'],['They made us in an hour.'],['You\'re not as invisible as you think.']],
  fortify:[['Sandbags up. Let them try.'],['Makes a body feel safer.']],
  patrol:[['Quiet as Mass out there.'],['Good to see your lads about.']],
  buy:[['Keys are yours, boss.'],['Mind her. She\'s a good shop.']],
  racket:[['Back room\'s open for business.'],['I never saw a thing.']],
  upgrade:[['Fresh paint. Better class of thirst.'],['Would you look at that. Beautiful.']],
  donate:[['Nobody ever shot the man who fixed the roof.'],['God bless you. And I\'ll say no more.']],
  bribe:[['Sergeant says he\'s gone deaf.'],['What envelope would that be?']]
 }
};
const TIERS=[['Corner','Extort and scout'],['Street','Fronts and rackets'],['Ward','A third crew, takeovers'],['District','Police on the payroll'],['City','Downtown, and a run for office']];

/* where each part of the screen came from */
const LABELS=[
 ['#infl','Influence, fear, popularity','s'],['#heat','Heat. Pale arc = this plan','s'],['#cash','Cash and plan cost','n'],['#lays','Overlays, with rivals','s'],['#date','Turn and date','s'],['#menu','Menu','s'],
 ['#acts','Actions for whatever is selected','s'],['#who','Boss, then crew leaders','s'],['#pie','Action wheel','s'],['#stack','Order stack. Tap a card to edit','s'],['#go','Start week','s'],
 ['#pane','Detail pane. Tap any name to follow it','s'],['#tabs','People and Businesses','n'],['#talk','Speaker','n'],['#goal','One goal at a time','m']];
