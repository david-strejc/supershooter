# Dead Letter — odkud se bere napětí

## Co si vzít ze tří her

**Dead Cells.** Sébastien Bénard popisuje [toleranci při odrazu a skládání průchozích prostředí](https://arstechnica.com/gaming/2019/07/war-stories-designing-dead-cells-was-a-marriage-of-man-and-machine/). Když hráč těsně mine hranu, chce pořád skočit. Pokud hra záměr respektuje, může si dovolit náročnější dopad. Kite má na odraz po opuštění hrany 97 ms a pamatuje si stisk skoku 140 ms. Obojí už fungovalo. Obtížnost proto roste tím, co hráč musí přečíst před dopadem. Pilu přeskočí, pod lisem potřebuje načasovat průchod a u pulzu musí počítat s druhou vlnou na opačné straně zdroje.

**Hades.** [Volba darů mění schopnosti a jejich kombinace](https://store.steampowered.com/app/1145360/Hades/). Silná volba změní hodnotu *další* volby. S Live Wire se vyplatí proletět střelou, protože uhýbací manévr zároveň vyšle granát. Když pak hráč najde Hunter, má důvod se pro něj vrátit. Nepřítel zasažený granátem dostává od Hunteru o 40 % větší poškození. S Tailwind místo toho vzniká důvod proběhnout přímo hlídkou. Stejná vzdálenost, jiné optimální rozhodnutí.

**Have a Nice Death.** [Kombinace zbraní a kouzel i vedlejší účinky kleteb](https://store.steampowered.com/app/1740720/Have_a_Nice_Death/) dávají síle cenu. V Dead Letter ji hráč zná před podpisem. Dvě buňky ze základních šesti znamenají o třetinu menší rezervu až do konce běhu. Za to dostane schopnost a dvojnásobek bodů za likvidaci. Nabídky se mění podle sektoru a seedu. Opakování po smrti zachová volbu. Hráč si může osvojit stejnou situaci a nemůže si opakováním přičítat bonusy.

## Tři rozhodnutí v jednom souboji

1. **Kam dopadnu?** Varování trvá 820 ms. Při rychlosti 9 m/s urazí Kite za tu dobu 7,38 m. Nebezpečný pás pily měří 4,8 m, takže při včasném rozhodnutí zbývá čas na průběh. Cyklus se zkracuje z 3,10 na 2,323 s. Délka výstrahy zůstává stejná, ubývá času na odpočinek. Zadní kolej nabízí objížďku za cenu horšího přístupu ke kořisti.
2. **Kdy odpovím?** Průlet střelou okamžitě vrací pohybové zdroje a připraví všechny zbraně. Na zesílenou salvu zbývá 1,25 s. Řetěz výměn trvá 1,42 s. Průlet sám řetěz neobnovuje. Vyčkání na ideální zásah tedy může stát násobič. Při výměně s Relay se oba bonusy násobí na 2,7125× před započtením řetězu. Bonus platí pro celou salvu včetně broků, po výstřelu propadne i při minutí.
3. **Zastavím se pro nález?** První poražená hlídka zaručí ukázku kořisti, potom přichází nález každé čtvrté zabití. Výměna je ruční. Volba mezi častějšími granáty, silnějším přepnutím a lovem označených cílů přežije checkpoint. Pět základních modelů zůstává dostupných kvůli pečetím a kombinacím s granáty.

## Co musí hráč rozlišit

Lanovka a průmyslové haly mají vlastní geometrii za tratí. Rychlejší pohyb blízkých hran vůči vzdáleným budovám ukazuje hloubku bez otřesu kamery. Vzdálená krajina používá reliéf z hloubkových map. Červený pás, název stroje a zvuk patří k místu kontaktu. Krátký šum na začátku výstřelu odliší zásah od hudby, dozvuk a nízký tón odliší jednotlivé zbraně. U rychlé zbraně trvá zvuk 120 ms při intervalu 87 ms, proto hlasitost klesá kvadraticky.

Automatický průchod prověřuje dosažitelnost všech třiceti sektorů. Samostatné scénáře ověřují cenu smlouvy, jednotlivé schopnosti, varování a kontakt, zvednutí zbraně i výpočet škody. Z těchto kontrol nelze vyčíst, jak často nováček pochopí výstrahu nebo zda zkušený hráč vždy volí stejnou kombinaci. To vyžaduje pozorování lidí při hře.

## Dva kurýři, jeden pohyb

[Poznámky k aktualizacím Dead Cells](https://dead-cells.com/patchnotes) ukazují, jak mění podmínka hodnotu útoku. Například kritický zásah může vrátit munici. [Popis změny legendárních předmětů](https://store.steampowered.com/news/posts/?appgroupname=Dead+Cells&appids=588650&enddate=1658241276&feed=steam_community_announcements) zdůrazňuje vazbu bonusu na konkrétní styl hry. Pro naši dvojici z toho plynou tři rozhodnutí.

* **Podmínka patří cíli.** Rook na dálku označí konkrétního protivníka. Kite má 1,65 s, aby se dostala na dosah 2,45 m. Po zásahu dostane tým o 0,65 s dříve další granát. Při ústupu funguje postup obráceně. Přepnutí bez zásahu bonus nepřidá. Střelba na jiný cíl nepromění značku v plošný násobič. Stejnou střelou nelze značku vícekrát spotřebovat.
* **Obrana mění pořadí útoků.** Bulwark se před výpadem přestane otáčet. První střela ze Zipline mu při základní síle vezme přibližně čtyři body ze 129. První sek po přepnutí způsobí 153 bodů díky slabině, druhému článku řetězu a Crosscutu. Bez označení způsobí 81 bodů. Kestrel naopak uniká ve vzduchu a prozradí přímku střelby. Na něj stačí čtyři přesné zásahy ze základní Zipline. Třetí sek odstraňuje blízké projektily, takže Kite má odpověď i na střelbu.
* **Čas je součástí ceny.** Při přepnutí zůstane pozice, rychlost, zdraví i rozběhnuté časovače. Lze vyplnit prodlevu zbraně druhým kurýrem, nelze ji zrušit mačkáním Tab. Jeden sled tří seků způsobí 172 bodů za 0,87 s, pokud se všechny trefí. Bodové DPS na kartě H nezahrnuje čas nutný k přiblížení, přesuny, zásahy dalších cílů ani podmíněné bonusy.

### Co má být čitelné i bez zastavení

Souvislá zlatá hrana vyznačuje nosný povrch, tyrkysová průchozí plošinu. Svislé koncovky ukazují poslední místo odrazu. Kombinace tvaru a barvy odlišuje dráhu od lan, kolejí a vodorovných trámů v pozadí. Vzdálené objekty ztrácejí kontrast podle skutečné hloubky ve světě. Obě hratelné koleje si ponechávají ostré obrysy. U protivníka ukazuje slovo BLADE nebo GUN účinnější útok, ubývající zlatý kruh označuje příležitost ke kombinaci.

Truhla na vyšší cestě přidá deset procent základního poškození právě držené zbraně, nejvýš čtyřikrát. To umožňuje vědomou volbu při nalezení truhly. Náhodný model z hlídky naopak vybízí ke změně stylu. Výměna varianty zachovává vylepšení daného typu zbraně. Otevřená truhla má identitu napříč návraty na checkpoint, aby se nevyplatilo úmyslně umírat.
