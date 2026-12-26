extends RefCounted
class_name PopulationDefs
## Static data for the citizen population: 1920s ethnic groups, their names,
## neighbourhoods, typical jobs, plus traits and the staff each kind of
## business employs. Tuning lives here; the generator is
## scripts/systems/population.gd.

const YEAR := 1925              ## the game's "now", for birth years
const DEFAULT_POPULATION := 10000

## Share of the city each group makes up. Each group except "american" also
## gets its own neighbourhood of roughly that share of blocks. The Irish are
## the largest group on purpose: they are the game's main thread.
## us_born_names: what second-generation kids are called (Joseph, not Giuseppe).
## surname_first: immigrants written family name first ("Wong Sing").
## bachelor_share: chance a household is a single man (Chinatown under the
## Exclusion Act was overwhelmingly men living in rooming houses).
const GROUPS := {
	"irish": {
		"label": "Irish", "share": 22.0, "district": "the Irish Patch", "bachelor_share": 0.18,
		"male": ["Patrick", "Michael", "John", "James", "Thomas", "William", "Joseph", "Daniel", "Francis", "Edward",
			"Dennis", "Timothy", "Cornelius", "Bartholomew", "Hugh", "Martin", "Peter", "Owen", "Terence", "Jeremiah",
			"Matthew", "Lawrence", "Eugene", "Charles", "Seamus", "Dermot", "Brendan", "Cathal", "Declan", "Kieran"],
		"female": ["Mary", "Bridget", "Margaret", "Catherine", "Ellen", "Anne", "Nora", "Julia", "Honora", "Kathleen",
			"Johanna", "Agnes", "Rose", "Delia", "Theresa", "Elizabeth", "Sarah", "Eileen", "Maureen", "Winifred",
			"Josephine", "Helen", "Alice", "Siobhan", "Nuala"],
		"male_us": [],
		"female_us": [],
		"surnames": ["Murphy", "Kelly", "O'Brien", "Sullivan", "Walsh", "O'Connor", "Ryan", "Byrne", "Doyle", "McCarthy",
			"Gallagher", "O'Neill", "Kennedy", "Lynch", "Murray", "Quinn", "Moore", "McLoughlin", "Carroll", "Connolly",
			"Daly", "Fitzgerald", "Brennan", "Burke", "Collins", "Flanagan", "Hennessy", "Keane", "Kavanagh", "Mahoney",
			"Moran", "Nolan", "O'Donnell", "O'Rourke", "Regan", "Shea", "Tierney", "Malone", "Costello", "Dolan",
			"Fogarty", "Healy", "Hogan", "Hurley", "Maguire", "McNamara", "Mulligan", "Noonan", "O'Malley", "Rafferty",
			"Sheehan", "Toomey", "Coughlin", "Duffy", "Cassidy", "Keating", "Finnegan", "Monaghan", "Dempsey", "Brady"],
	},
	"italian": {
		"label": "Italian", "share": 18.0, "district": "Little Italy", "bachelor_share": 0.22,
		"male": ["Giuseppe", "Giovanni", "Antonio", "Salvatore", "Francesco", "Vincenzo", "Pasquale", "Domenico", "Luigi", "Angelo",
			"Carmine", "Rocco", "Michele", "Pietro", "Gaetano", "Carlo", "Raffaele", "Nicola", "Sebastiano", "Vito",
			"Alfonso", "Benedetto", "Calogero", "Emilio", "Gennaro", "Ignazio", "Lorenzo", "Filippo"],
		"female": ["Maria", "Giuseppina", "Rosa", "Anna", "Concetta", "Carmela", "Francesca", "Antonietta", "Angela", "Teresa",
			"Lucia", "Filomena", "Assunta", "Rosaria", "Grazia", "Caterina", "Vincenza", "Margherita", "Nunzia", "Santa"],
		"male_us": ["Joseph", "Frank", "Anthony", "Sam", "John", "Charles", "James", "Louis", "Michael", "Peter", "Tony", "Dominic"],
		"female_us": ["Mary", "Rose", "Josephine", "Lena", "Angelina", "Theresa", "Anna", "Frances", "Philomena", "Lucy"],
		"surnames": ["Russo", "Esposito", "Romano", "Colombo", "Ricci", "Marino", "Greco", "Bruno", "Gallo", "Conti",
			"De Luca", "Costa", "Giordano", "Mancini", "Rizzo", "Lombardi", "Moretti", "Barbieri", "Fontana", "Santoro",
			"Rinaldi", "Caruso", "Ferrara", "Leone", "Longo", "Gentile", "Martinelli", "Vitale", "Lombardo", "Coppola",
			"De Santis", "D'Angelo", "Parisi", "Ferraro", "Bianco", "Marini", "Grasso", "Messina", "Palumbo", "Farina",
			"Amato", "Mazza", "Testa", "Pellegrino", "Carbone", "Barone", "Caputo", "Fiore", "De Rosa", "Basile",
			"Battaglia", "Pagano", "Ruggiero", "Sorrentino", "D'Amico", "Orlando", "Scalise", "Tedesco", "Licata", "Cusumano"],
	},
	"jewish": {
		"label": "Jewish", "share": 13.0, "district": "the Jewish Quarter", "bachelor_share": 0.15,
		"male": ["Abraham", "Isaac", "Jacob", "Samuel", "Morris", "Max", "Louis", "Harry", "Benjamin", "Solomon",
			"Isidore", "Hyman", "Meyer", "Moses", "Nathan", "Herman", "Julius", "Saul", "Barnet", "Mendel",
			"Hirsch", "Chaim", "Israel", "Reuben", "Aaron", "David", "Joseph", "Sol"],
		"female": ["Sarah", "Rebecca", "Rose", "Fannie", "Ida", "Bessie", "Anna", "Minnie", "Esther", "Lena",
			"Celia", "Yetta", "Gussie", "Molly", "Pauline", "Sadie", "Dora", "Leah", "Rachel", "Miriam",
			"Hannah", "Golda", "Rivka", "Bella", "Tillie", "Jennie", "Pearl"],
		"male_us": ["Irving", "Sidney", "Seymour", "Milton", "Bernard", "Stanley", "Arthur", "Leonard", "Herbert", "Murray", "Norman", "Harold"],
		"female_us": ["Sylvia", "Ruth", "Florence", "Shirley", "Evelyn", "Gertrude", "Lillian", "Beatrice", "Frances", "Helen", "Estelle"],
		"surnames": ["Cohen", "Levy", "Goldberg", "Friedman", "Schwartz", "Rosenberg", "Katz", "Kaplan", "Shapiro", "Weiss",
			"Goldstein", "Klein", "Rubin", "Greenberg", "Rosen", "Feldman", "Silverman", "Horowitz", "Bernstein", "Levine",
			"Abramowitz", "Gold", "Stein", "Adler", "Epstein", "Rabinowitz", "Margolis", "Kessler", "Fishman", "Berman",
			"Hoffman", "Blum", "Weinberg", "Pearlman", "Zuckerman", "Mandel", "Gottlieb", "Lefkowitz", "Moskowitz", "Applebaum",
			"Birnbaum", "Kornfeld", "Lieberman", "Teitelbaum", "Halpern", "Perlmutter", "Grossman", "Sachs", "Gelb", "Wexler"],
	},
	"german": {
		"label": "German", "share": 11.0, "district": "Germantown", "bachelor_share": 0.15,
		"male": ["Johann", "Heinrich", "Friedrich", "Wilhelm", "Karl", "Hermann", "Georg", "August", "Otto", "Ludwig",
			"Ernst", "Gustav", "Fritz", "Hans", "Paul", "Franz", "Rudolf", "Konrad", "Walter", "Emil", "Albert", "Bernhard"],
		"female": ["Anna", "Maria", "Elisabeth", "Katharina", "Margaretha", "Wilhelmina", "Louise", "Emma", "Bertha", "Frieda",
			"Martha", "Clara", "Helene", "Dorothea", "Gertrud", "Elsa", "Hedwig", "Minna", "Augusta", "Johanna", "Lina", "Ottilie"],
		"male_us": ["John", "Henry", "Frederick", "William", "Charles", "George", "Louis", "Herman", "Carl", "Walter", "Edward"],
		"female_us": ["Anna", "Emma", "Bertha", "Clara", "Martha", "Louise", "Elsie", "Dorothy", "Ruth", "Gertrude", "Irma"],
		"surnames": ["Mueller", "Schmidt", "Schneider", "Fischer", "Weber", "Meyer", "Wagner", "Becker", "Schulz", "Hoffmann",
			"Schaefer", "Koch", "Bauer", "Richter", "Wolf", "Schroeder", "Neumann", "Schwarz", "Zimmermann", "Braun",
			"Krueger", "Hartmann", "Lange", "Werner", "Schmitz", "Krause", "Lehmann", "Schulze", "Maier", "Koehler",
			"Herrmann", "Koenig", "Huber", "Kaiser", "Fuchs", "Lang", "Scholz", "Jung", "Hahn", "Vogel",
			"Keller", "Berger", "Winkler", "Roth", "Beck", "Lorenz", "Baumann", "Albrecht", "Schuster", "Brandt", "Haas", "Vogt"],
	},
	"polish": {
		"label": "Polish", "share": 9.0, "district": "Little Poland", "bachelor_share": 0.2,
		"male": ["Stanislaw", "Jan", "Jozef", "Wladyslaw", "Kazimierz", "Franciszek", "Antoni", "Wojciech", "Tadeusz", "Andrzej",
			"Piotr", "Stefan", "Michal", "Bronislaw", "Zygmunt", "Boleslaw", "Henryk", "Marian", "Walenty", "Ignacy"],
		"female": ["Maria", "Anna", "Zofia", "Jadwiga", "Stanislawa", "Helena", "Katarzyna", "Agnieszka", "Marianna", "Franciszka",
			"Wiktoria", "Rozalia", "Apolonia", "Bronislawa", "Genowefa", "Jozefa", "Leokadia", "Wanda"],
		"male_us": ["Stanley", "John", "Joseph", "Walter", "Frank", "Casimir", "Chester", "Edward", "Anthony", "Henry"],
		"female_us": ["Stella", "Helen", "Sophie", "Genevieve", "Wanda", "Josephine", "Jean", "Lottie", "Irene"],
		"surnames": ["Nowak", "Kowalski", "Wisniewski", "Wojcik", "Kowalczyk", "Kaminski", "Lewandowski", "Zielinski", "Szymanski", "Wozniak",
			"Dabrowski", "Kozlowski", "Jankowski", "Mazur", "Wojciechowski", "Kwiatkowski", "Krawczyk", "Kaczmarek", "Piotrowski", "Grabowski",
			"Zajac", "Pawlowski", "Michalski", "Krol", "Wieczorek", "Jablonski", "Wrobel", "Majewski", "Olszewski", "Malinowski",
			"Jaworski", "Adamczyk", "Dudek", "Gorski", "Pawlak", "Sikora", "Walczak", "Rutkowski", "Szewczyk", "Ostrowski"],
	},
	"russian": {
		"label": "Russian", "share": 5.0, "district": "Little Russia", "bachelor_share": 0.25,
		"male": ["Ivan", "Nikolai", "Vasily", "Pyotr", "Mikhail", "Alexei", "Dmitri", "Sergei", "Fyodor", "Grigori",
			"Andrei", "Boris", "Konstantin", "Pavel", "Stepan", "Semyon", "Vladimir", "Yuri", "Leonid", "Viktor"],
		"female": ["Anna", "Maria", "Olga", "Tatiana", "Natalia", "Yelena", "Irina", "Ekaterina", "Vera", "Nadezhda",
			"Lyudmila", "Sofia", "Daria", "Ksenia", "Anastasia", "Galina", "Zinaida", "Valentina"],
		"male_us": ["John", "Michael", "Peter", "Nicholas", "Paul", "Alexander", "George", "Walter"],
		"female_us": ["Mary", "Anna", "Helen", "Olga", "Vera", "Sophie", "Nina", "Katherine"],
		"surnames": ["Ivanov", "Petrov", "Smirnov", "Kuznetsov", "Popov", "Sokolov", "Lebedev", "Kozlov", "Novikov", "Morozov",
			"Volkov", "Solovyov", "Vasiliev", "Zaitsev", "Pavlov", "Semyonov", "Golubev", "Vinogradov", "Bogdanov", "Vorobyov",
			"Fyodorov", "Mikhailov", "Belyaev", "Tarasov", "Belov", "Komarov", "Orlov", "Makarov", "Andreev", "Kovalyov",
			"Gusev", "Titov", "Kuzmin", "Baranov", "Kulikov", "Stepanov", "Yakovlev", "Sorokin", "Zakharov", "Borisov"],
	},
	"black": {
		"label": "Black American", "share": 7.0, "district": "Bronzeville", "bachelor_share": 0.2,
		"male": ["James", "John", "Willie", "William", "George", "Charles", "Robert", "Henry", "Joe", "Sam",
			"Jesse", "Eddie", "Arthur", "Walter", "Louis", "Clarence", "Leroy", "Roosevelt", "Booker", "Fred",
			"Ernest", "Elijah", "Moses", "Isaiah", "Otis", "Rufus", "Lucius", "Cleveland"],
		"female": ["Mary", "Annie", "Mattie", "Lillie", "Bessie", "Hattie", "Ella", "Minnie", "Rosa", "Lula",
			"Willie Mae", "Fannie", "Sarah", "Cora", "Alberta", "Josephine", "Pearl", "Ida", "Essie", "Viola",
			"Georgia", "Louise", "Odessa", "Ethel", "Daisy", "Mabel"],
		"male_us": [],
		"female_us": [],
		"surnames": ["Johnson", "Williams", "Smith", "Jones", "Brown", "Jackson", "Davis", "Harris", "Robinson", "Thomas",
			"Washington", "Jefferson", "Walker", "Taylor", "Lewis", "Moore", "White", "Wilson", "Green", "Jenkins",
			"Freeman", "Coleman", "Banks", "Mitchell", "Hall", "Hill", "Turner", "Carter", "Henderson", "Bell",
			"Simmons", "Butler", "Gaines", "Dixon", "Holmes", "Woods", "Gibson", "Bryant", "Ford", "Hawkins"],
		"always_us_born": true,   ## Great Migration from the South, not from abroad
	},
	"chinese": {
		"label": "Chinese", "share": 3.0, "district": "Chinatown", "bachelor_share": 0.75, "surname_first": true,
		"male": ["Sing", "Wing", "Kee", "Hop", "Lun", "Fook", "Yuen", "Chong", "Hing", "Toy",
			"Quong", "Gin", "Poy", "Sam", "Lung", "Tong", "Shew", "Ming"],
		"female": ["Mei", "Ling", "Lan", "Yee", "Ying", "Jun", "Mui", "Kum", "Lai", "Oy", "Fung", "Sui"],
		"male_us": ["Charlie", "Henry", "George", "Frank", "Thomas", "Harry", "Walter", "Edward", "Albert"],
		"female_us": ["Rose", "Mary", "Alice", "Lily", "Ruby", "Grace", "Helen", "Florence", "Pearl"],
		"surnames": ["Wong", "Lee", "Chin", "Chan", "Eng", "Yee", "Fong", "Louie", "Lum", "Gee",
			"Moy", "Jung", "Leong", "Tom", "Woo", "Quan", "Mar", "Hom", "Dong", "Ng",
			"Ong", "Kwong", "Tam", "Lau", "Ho", "Wu", "Seto", "Yip", "Low", "Hong"],
	},
	"american": {
		"label": "Yankee", "share": 12.0, "district": "Uptown", "bachelor_share": 0.18,
		"male": ["John", "William", "James", "George", "Charles", "Robert", "Frank", "Edward", "Henry", "Harry",
			"Walter", "Arthur", "Albert", "Clarence", "Fred", "Harold", "Paul", "Raymond", "Richard", "Roy",
			"Ralph", "Howard", "Earl", "Herbert", "Elmer", "Lloyd", "Chester"],
		"female": ["Mary", "Helen", "Margaret", "Dorothy", "Ruth", "Mildred", "Elizabeth", "Frances", "Anna", "Evelyn",
			"Marie", "Alice", "Florence", "Lillian", "Virginia", "Edna", "Gladys", "Ethel", "Irene", "Grace",
			"Hazel", "Mabel", "Louise", "Edith", "Doris"],
		"male_us": [],
		"female_us": [],
		"surnames": ["Smith", "Johnson", "Brown", "Miller", "Davis", "Wilson", "Anderson", "Taylor", "Thomas", "Moore",
			"Martin", "Thompson", "White", "Clark", "Lewis", "Walker", "Hall", "Allen", "Young", "King",
			"Wright", "Scott", "Baker", "Adams", "Nelson", "Hill", "Campbell", "Mitchell", "Roberts", "Carter",
			"Phillips", "Evans", "Turner", "Parker", "Edwards", "Stewart", "Rogers", "Cook", "Morgan", "Cooper",
			"Howard", "Ward", "Bailey", "Hughes", "Bennett", "Barnes", "Hayes", "Porter", "Spencer", "Whitfield",
			"Prescott", "Ellsworth", "Thornton", "Bradford", "Sheldon"],
		"always_us_born": true,
	},
}

## Share of households in a neighbourhood that belong to its own group; the
## rest are drawn from the city-wide mix (Chinese families rarely live
## outside Chinatown).
const DISTRICT_LOYALTY := 0.78
const OUTSIDER_WEIGHT_SCALE := {"chinese": 0.15}

## Personality. Adults get one or two, teenagers one.
const TRAITS := [
	"Hot-headed", "Loyal", "Greedy", "Devout", "Drinker", "Gambler", "Ambitious", "Cautious",
	"Tight-lipped", "Gossip", "Tough", "Charming", "Crooked", "Honest", "Bookish", "Lazy",
	"Hard-working", "Superstitious", "Proud", "Thrifty", "Sharp-eyed", "Brawler", "Sweet-talker", "Bitter",
]
## Pairs that should never appear on the same person.
const TRAIT_CLASHES := [
	["Crooked", "Honest"], ["Lazy", "Hard-working"], ["Cautious", "Hot-headed"],
	["Tight-lipped", "Gossip"], ["Thrifty", "Gambler"], ["Bookish", "Brawler"],
]

## Residence buildings. Capacities are relative; the generator scales them
## so all homes together house the target population.
const HOME_KINDS := {
	"Tenement":      {"weight": 6, "size_min": 30, "size_max": 60, "single_bias": 0.0},
	"Rooming house": {"weight": 2, "size_min": 15, "size_max": 30, "single_bias": 0.6},
	"Row houses":    {"weight": 3, "size_min": 8,  "size_max": 16, "single_bias": -0.1},
}

## Household shapes (weights before each group's bachelor share is applied).
const HOUSEHOLD_KINDS := {"family": 58, "widowed": 10, "siblings": 6, "elderly": 8}

## Staff each business type employs: owner title, staff titles, headcount range.
## Titles in FEMALE_JOBS go to women, ANY_GENDER_JOBS to anyone, the rest to men.
const BUSINESS_STAFF := {
	Business.EconType.CAFE:               {"owner": "Proprietor", "staff": ["Waiter", "Counterman"], "min": 1, "max": 3},
	Business.EconType.CONVENIENCE_STORE:  {"owner": "Grocer", "staff": ["Clerk", "Delivery boy"], "min": 1, "max": 2},
	Business.EconType.RESTAURANT:         {"owner": "Restaurateur", "staff": ["Cook", "Waiter", "Dishwasher", "Waitress"], "min": 3, "max": 6},
	Business.EconType.BAR:                {"owner": "Saloonkeeper", "staff": ["Bartender", "Bouncer"], "min": 1, "max": 3},
	Business.EconType.POOL_HALL:          {"owner": "Proprietor", "staff": ["Rack boy", "Attendant"], "min": 1, "max": 2},
	Business.EconType.DELI:               {"owner": "Proprietor", "staff": ["Counterman", "Clerk"], "min": 1, "max": 3},
	Business.EconType.NIGHTCLUB:          {"owner": "Club owner", "staff": ["Waiter", "Musician", "Hatcheck girl", "Doorman", "Dancer", "Bartender"], "min": 6, "max": 12},
	Business.EconType.CAR_WASH:           {"owner": "Proprietor", "staff": ["Washer"], "min": 2, "max": 4},
	Business.EconType.BARBERSHOP:         {"owner": "Master barber", "staff": ["Barber", "Shoeshine boy"], "min": 1, "max": 3},
	Business.EconType.SALON:              {"owner": "Proprietress", "staff": ["Hairdresser", "Manicurist"], "min": 1, "max": 3},
	Business.EconType.NAIL_TATTOO:        {"owner": "Proprietor", "staff": ["Tattooist", "Manicurist"], "min": 1, "max": 2},
	Business.EconType.GYM:                {"owner": "Gym owner", "staff": ["Trainer", "Boxer"], "min": 2, "max": 4},
	Business.EconType.AUTO_BODY:          {"owner": "Garage owner", "staff": ["Mechanic"], "min": 2, "max": 4},
	Business.EconType.CONTRACTOR:         {"owner": "Contractor", "staff": ["Carpenter", "Bricklayer", "Laborer"], "min": 5, "max": 12},
	Business.EconType.WASTE_HAULING:      {"owner": "Hauling boss", "staff": ["Hauler", "Driver"], "min": 4, "max": 8},
	Business.EconType.REAL_ESTATE_AGENCY: {"owner": "Realtor", "staff": ["Agent", "Clerk"], "min": 1, "max": 3},
	Business.EconType.WHOLESALE_SUPPLIER: {"owner": "Wholesaler", "staff": ["Stock man", "Driver", "Clerk"], "min": 4, "max": 8},
	Business.EconType.VENDING_SUPPLIER:   {"owner": "Proprietor", "staff": ["Route man"], "min": 2, "max": 4},
	Business.EconType.HOLDING_COMPANY:    {"owner": "Director", "staff": ["Clerk", "Bookkeeper"], "min": 1, "max": 3},
	Business.EconType.PROPERTY_INVESTMENTS: {"owner": "Investor", "staff": ["Clerk", "Rent collector"], "min": 1, "max": 3},
	Business.EconType.FINANCIAL_SERVICES: {"owner": "Banker", "staff": ["Teller", "Bookkeeper", "Clerk"], "min": 3, "max": 6},
	Business.EconType.RESIDENCE:          {"owner": "Landlord", "staff": ["Janitor"], "min": 0, "max": 1},
	Business.EconType.CHURCH:             {"owner": "Parish priest", "staff": ["Curate", "Sexton", "Housekeeper"], "min": 1, "max": 3},
	Business.EconType.WAREHOUSE:          {"owner": "Warehouseman", "staff": ["Laborer", "Teamster", "Clerk"], "min": 2, "max": 5},
	Business.EconType.FACTORY:            {"owner": "Factory boss", "staff": ["Factory hand", "Machinist", "Foreman", "Laborer", "Clerk"], "min": 20, "max": 40},
	Business.EconType.DOCK_SHED:          {"owner": "Wharfinger", "staff": ["Longshoreman", "Dockworker", "Checker", "Teamster", "Clerk"], "min": 15, "max": 30},
}
const FEMALE_JOBS := ["Housekeeper", "Waitress", "Hatcheck girl", "Dancer", "Hairdresser", "Manicurist", "Proprietress"]
const ANY_GENDER_JOBS := ["Clerk", "Musician", "Bookkeeper", "Counterman", "Cook"]
const YOUTH_JOBS := ["Delivery boy", "Rack boy", "Shoeshine boy"]   ## open to 14 and up

## Jobs outside the map (factories, docks, the force, other people's homes),
## for working people the city's businesses don't employ. Base weights, then
## per-group multipliers give each community its era-typical trades.
const OUTSIDE_JOBS_MALE := {
	"Factory hand": 6, "Laborer": 6, "Dockworker": 3, "Teamster": 3, "Railroad man": 2, "Clerk": 3,
	"Streetcar conductor": 2, "Machinist": 2, "Carpenter": 2, "Bricklayer": 2, "Peddler": 2, "Tailor": 1,
	"Policeman": 1, "Fireman": 1, "Salesman": 2, "Printer": 1, "Meatpacker": 2, "Steel mill hand": 2,
	"Pullman porter": 0, "Laundryman": 0, "Cook": 1, "Baker": 1, "Garment worker": 1, "Bookkeeper": 1,
	"Chauffeur": 1, "Newspaper man": 1, "Ward heeler": 0, "Longshoreman": 1,
}
const OUTSIDE_JOBS_FEMALE := {
	"Domestic servant": 4, "Seamstress": 3, "Garment worker": 3, "Laundress": 2, "Telephone operator": 2,
	"Typist": 2, "Shop girl": 3, "Schoolteacher": 1, "Nurse": 1, "Factory hand": 3, "Cigar roller": 1,
}
const OUTSIDE_JOB_BIAS := {
	"irish": {"Policeman": 8, "Fireman": 5, "Dockworker": 2, "Longshoreman": 3, "Teamster": 2, "Ward heeler": 3,
		"Domestic servant": 3, "Nurse": 2, "Telephone operator": 2, "Schoolteacher": 2},
	"italian": {"Laborer": 2, "Bricklayer": 3, "Peddler": 2, "Dockworker": 2, "Garment worker": 3, "Seamstress": 2, "Baker": 2},
	"jewish": {"Tailor": 6, "Garment worker": 5, "Peddler": 3, "Clerk": 2, "Salesman": 2, "Cigar roller": 3, "Bookkeeper": 2},
	"german": {"Machinist": 3, "Baker": 4, "Carpenter": 2, "Printer": 2, "Domestic servant": 2, "Seamstress": 2},
	"polish": {"Steel mill hand": 4, "Meatpacker": 4, "Factory hand": 2, "Domestic servant": 2},
	"russian": {"Factory hand": 2, "Machinist": 2, "Meatpacker": 3, "Steel mill hand": 2},
	"black": {"Pullman porter": 12, "Laborer": 2, "Meatpacker": 3, "Chauffeur": 3, "Cook": 2,
		"Domestic servant": 4, "Laundress": 4},
	"chinese": {"Laundryman": 40, "Cook": 10, "Peddler": 0.2, "Policeman": 0, "Fireman": 0, "Ward heeler": 0},
	"american": {"Clerk": 3, "Salesman": 3, "Bookkeeper": 3, "Railroad man": 2, "Newspaper man": 2,
		"Typist": 3, "Telephone operator": 2, "Schoolteacher": 3},
}


static func group_keys() -> Array:
	return GROUPS.keys()


static func label(group: String) -> String:
	return GROUPS[group]["label"]


static func district_name(group: String) -> String:
	return GROUPS[group]["district"]


## Picks a key from {key: weight}.
static func pick_weighted(weights: Dictionary, rng: RandomNumberGenerator):
	var total := 0.0
	for k in weights:
		total += float(weights[k])
	var roll := rng.randf() * total
	var acc := 0.0
	var last = null
	for k in weights:
		var w := float(weights[k])
		if w <= 0.0:
			continue
		acc += w
		last = k
		if roll < acc:
			return k
	return last


static func pick(list: Array, rng: RandomNumberGenerator):
	return list[rng.randi_range(0, list.size() - 1)]


static func is_job_for(title: String, gender: String, age: int) -> bool:
	if title in YOUTH_JOBS:
		return gender == "M" and age >= 14 and age <= 19
	if age < 16:
		return false
	if title in FEMALE_JOBS:
		return gender == "F"
	if title in ANY_GENDER_JOBS:
		return true
	return gender == "M"


# ---------------------------------------------------------------- attributes

## Every citizen's abilities, 1-10. Most people land 2-5; 8+ is rare, so
## good recruits have to be found. Ethnicity never affects them: age,
## traits and job do.
const ATTRIBUTES := [
	"brains", "business", "charm",                               # head
	"fists", "firearms", "blades", "driving", "explosives",     # hands
	"menace", "nerve", "loyalty",                                 # spirit
]
const PHYSICAL_ATTRIBUTES := ["fists", "firearms", "blades", "driving", "explosives"]
const ATTRIBUTE_MEAN := 3.4
const ATTRIBUTE_SPREAD := 1.3

## What a gangster is good for, from their attributes (averaged).
const ROLES := {
	"muscle":     ["fists", "menace"],
	"gunman":     ["firearms", "nerve"],
	"wheelman":   ["driving"],
	"bookkeeper": ["brains", "business"],
	"fixer":      ["charm", "brains"],
}

const TRAIT_EFFECTS := {
	"Hot-headed":    {"menace": 1, "nerve": 1, "brains": -1},
	"Loyal":         {"loyalty": 3},
	"Greedy":        {"business": 1, "loyalty": -2},
	"Devout":        {"loyalty": 1, "menace": -1},
	"Drinker":       {"brains": -1, "driving": -1, "charm": 1},
	"Gambler":       {"business": -1, "nerve": 1},
	"Ambitious":     {"business": 1, "nerve": 1, "loyalty": -1},
	"Cautious":      {"brains": 1, "nerve": -1},
	"Tight-lipped":  {"loyalty": 2},
	"Gossip":        {"charm": 1, "loyalty": -2},
	"Tough":         {"fists": 2, "nerve": 2, "menace": 1},
	"Charming":      {"charm": 3},
	"Crooked":       {"business": 1, "loyalty": -1},
	"Honest":        {"loyalty": 1, "menace": -1},
	"Bookish":       {"brains": 3, "fists": -1},
	"Lazy":          {"business": -1, "nerve": -1},
	"Hard-working":  {"business": 1},
	"Superstitious": {"brains": -1},
	"Proud":         {"nerve": 2},
	"Thrifty":       {"business": 2},
	"Sharp-eyed":    {"firearms": 2, "brains": 1},
	"Brawler":       {"fists": 3, "menace": 1},
	"Sweet-talker":  {"charm": 2, "loyalty": -1},
	"Bitter":        {"menace": 1, "loyalty": -2},
}

const JOB_EFFECTS := {
	"Dockworker": {"fists": 2, "menace": 1}, "Longshoreman": {"fists": 2, "menace": 1},
	"Laborer": {"fists": 1}, "Steel mill hand": {"fists": 1, "explosives": 1}, "Meatpacker": {"fists": 1, "blades": 2},
	"Teamster": {"driving": 3, "fists": 1}, "Chauffeur": {"driving": 4}, "Driver": {"driving": 3},
	"Route man": {"driving": 2}, "Hauler": {"driving": 2, "fists": 1}, "Delivery boy": {"driving": 1},
	"Hauling boss": {"driving": 1, "menace": 1, "business": 2},
	"Policeman": {"firearms": 3, "fists": 1, "menace": 1, "nerve": 1}, "Police sergeant": {"firearms": 3, "brains": 1, "menace": 1, "nerve": 2},
	"Police captain": {"firearms": 2, "brains": 2, "menace": 2, "nerve": 2}, "Fireman": {"nerve": 3, "fists": 1},
	"Bouncer": {"fists": 2, "menace": 2}, "Doorman": {"fists": 1, "menace": 2},
	"Boxer": {"fists": 4, "nerve": 1}, "Trainer": {"fists": 2}, "Gym owner": {"fists": 2, "business": 1},
	"Bookkeeper": {"brains": 2, "business": 1}, "Clerk": {"brains": 1}, "Teller": {"brains": 1, "business": 1},
	"Banker": {"business": 3, "brains": 1}, "Director": {"business": 3, "brains": 1}, "Investor": {"business": 3},
	"Realtor": {"business": 2, "charm": 1}, "Agent": {"charm": 1, "business": 1}, "Rent collector": {"menace": 2},
	"Landlord": {"business": 2}, "Proprietor": {"business": 2}, "Proprietress": {"business": 2}, "Grocer": {"business": 2},
	"Restaurateur": {"business": 2}, "Club owner": {"business": 2, "charm": 1}, "Master barber": {"business": 1, "blades": 2},
	"Saloonkeeper": {"business": 2, "charm": 1}, "Bartender": {"charm": 1}, "Wholesaler": {"business": 3},
	"Contractor": {"business": 2, "explosives": 2}, "Bricklayer": {"explosives": 1}, "Carpenter": {"explosives": 1},
	"Garage owner": {"business": 1, "driving": 2}, "Mechanic": {"driving": 2, "explosives": 1}, "Machinist": {"brains": 1, "explosives": 1},
	"Barber": {"blades": 2}, "Tailor": {"blades": 1}, "Cook": {"blades": 1}, "Tattooist": {"blades": 1},
	"Ward heeler": {"charm": 3, "menace": 1}, "Salesman": {"charm": 2}, "Peddler": {"charm": 1, "business": 1},
	"Newspaper man": {"brains": 1, "charm": 1}, "Printer": {"brains": 1}, "Pullman porter": {"charm": 1},
	"Musician": {"charm": 1}, "Dancer": {"charm": 1}, "Hatcheck girl": {"charm": 1}, "Waitress": {"charm": 1},
	"Schoolteacher": {"brains": 2}, "Nurse": {"brains": 1, "nerve": 1}, "Typist": {"brains": 1},
	"Telephone operator": {"brains": 1}, "Newsboy": {"charm": 1}, "Bootblack": {"charm": 1}, "Shoeshine boy": {"charm": 1},
	"Out of work": {"loyalty": -1},
}
