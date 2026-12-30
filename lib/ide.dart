import 'hitung.dart';

/// Tempat terkenal per kota atau provinsi, untuk ide kegiatan tanpa internet.
const _ide = '''
Jakarta|Kota Tua;Monas;Taman Mini Indonesia Indah;Ancol;Museum Nasional;Kepulauan Seribu
Bogor|Kebun Raya Bogor;Taman Safari;Curug Cilember;Museum Zoologi
Puncak|Taman Safari;Kebun Teh Gunung Mas;Taman Bunga Nusantara;Kebun Raya Cibodas
Bandung|Jalan Braga;Gedung Sate;Kawah Putih;Museum Geologi;Tebing Keraton;Trans Studio
Lembang|Tangkuban Parahu;Floating Market;Orchid Forest Cikole;Farmhouse;Observatorium Bosscha
Garut|Gunung Papandayan;Kawah Kamojang;Candi Cangkuang;Situ Bagendit;Pemandian air panas Cipanas
Pangandaran|Pantai Pangandaran;Green Canyon;Pantai Batu Karas;Pantai Batu Hiu;Citumang
Cirebon|Keraton Kasepuhan;Gua Sunyaragi;Kampung batik Trusmi;Masjid Agung Sang Cipta Rasa
Anyer|Pantai Anyer;Mercusuar Cikoneng;Pantai Carita
Semarang|Lawang Sewu;Kota Lama;Sam Poo Kong;Masjid Agung Jawa Tengah;Candi Gedong Songo
Solo|Keraton Surakarta;Pura Mangkunegaran;Pasar Gede;Kampung Batik Laweyan;Masjid Raya Sheikh Zayed
Magelang|Candi Borobudur;Candi Mendut;Punthuk Setumbu;Ketep Pass
Borobudur|Candi Borobudur;Candi Mendut;Candi Pawon;Punthuk Setumbu;Bukit Rhema
Dieng|Bukit Sikunir;Telaga Warna;Kawah Sikidang;Kompleks Candi Arjuna;Batu Ratapan Angin
Karimunjawa|Pulau Menjangan Kecil;Pantai Tanjung Gelam;Bukit Love;Snorkeling
Yogyakarta|Malioboro;Keraton Yogyakarta;Taman Sari;Candi Prambanan;Museum Ullen Sentalu;Alun-Alun Kidul
Gunungkidul|Goa Jomblang;Goa Pindul;Pantai Indrayanti;Pantai Timang;Gunung Api Purba Nglanggeran
Surabaya|Tugu Pahlawan;Jalan Tunjungan;House of Sampoerna;Jembatan Suramadu;Kebun Binatang Surabaya
Malang|Kampung Warna-Warni Jodipan;Kayutangan Heritage;Alun-Alun Tugu;Candi Singosari;Pantai Balekambang
Batu|Jawa Timur Park;Museum Angkut;Batu Night Spectacular;Coban Rondo;Selecta
Gunung Bromo|Penanjakan;Kawah Bromo;Pasir Berbisik;Bukit Teletubbies;Air Terjun Madakaripura
Banyuwangi|Kawah Ijen;Taman Nasional Baluran;Pantai Pulau Merah;De Djawatan;Taman Nasional Alas Purwo
Kawah Ijen|Kawah Ijen;Taman Nasional Baluran;De Djawatan
Jember|Pantai Papuma;Pantai Watu Ulo;Kebun kopi dan kakao
Bali|Pura Tanah Lot;Pura Uluwatu;Garuda Wisnu Kencana;Sawah Tegallalang;Pura Ulun Danu Beratan;Desa Penglipuran
Ubud|Monkey Forest;Sawah Tegallalang;Pasar Seni Ubud;Campuhan Ridge Walk;Pura Tirta Empul;Goa Gajah
Nusa Penida|Pantai Kelingking;Angel's Billabong;Broken Beach;Crystal Bay;Diamond Beach
Bedugul|Pura Ulun Danu Beratan;Kebun Raya Bali;Danau Buyan
Kintamani|Danau Batur;Gunung Batur;Desa Penglipuran
Lovina|Melihat lumba-lumba;Air Terjun Gitgit;Pemandian air panas Banjar
NTB|Bukit Merese;Pantai Tanjung Aan;Desa Sade;Air Terjun Tiu Kelep;Gili Trawangan;Islamic Center Mataram
Gili Trawangan|Snorkeling bersama penyu;Bersepeda keliling pulau;Gili Meno;Gili Air
Gunung Rinjani|Danau Segara Anak;Sembalun;Air Terjun Sendang Gile;Air Terjun Tiu Kelep
Labuan Bajo|Pulau Padar;Pulau Komodo;Pink Beach;Manta Point;Pulau Kanawa;Goa Rangko
Pulau Padar|Pulau Padar;Pulau Komodo;Pink Beach;Manta Point
Pulau Komodo|Pulau Komodo;Pulau Padar;Pink Beach;Manta Point
Ende|Danau Kelimutu;Rumah Pengasingan Bung Karno
Kelimutu|Danau Kelimutu;Desa Moni
Waingapu|Bukit Wairinding;Pantai Walakiri;Air Terjun Tanggedu
Kupang|Pantai Lasiana;Goa Kristal;Air Terjun Oenesu
Medan|Istana Maimun;Masjid Raya Al-Mashun;Rumah Tjong A Fie
Danau Toba|Pulau Samosir;Desa Tomok;Huta Siallagan;Air Terjun Sipiso-piso;Bukit Holbung
Berastagi|Gunung Sibayak;Bukit Gundaling;Pasar Buah Berastagi;Desa Lingga
Bukit Lawang|Melihat orangutan;Tubing Sungai Bahorok
Nias|Lompat batu Bawomataluo;Pantai Sorake;Pantai Lagundri
Banda Aceh|Masjid Raya Baiturrahman;Museum Tsunami;PLTD Apung;Pantai Lampuuk
Sabang|Tugu Kilometer Nol;Pantai Iboih;Pulau Rubiah;Pantai Gapang
Padang|Pantai Air Manis;Masjid Raya Sumatera Barat;Jembatan Siti Nurbaya
Bukittinggi|Jam Gadang;Ngarai Sianok;Lobang Jepang;Danau Maninjau;Istana Pagaruyung
Palembang|Jembatan Ampera;Benteng Kuto Besak;Pulau Kemaro
Bandar Lampung|Pulau Pahawang;Taman Nasional Way Kambas;Pantai Mutun
Belitung|Pantai Tanjung Tinggi;Pulau Lengkuas;Pantai Tanjung Kelayang;Danau Kaolin
Batam|Jembatan Barelang;Nagoya;Pulau Galang
Bintan|Pantai Trikora;Lagoi;Pulau Penyengat;Gurun Pasir Busung
Pontianak|Tugu Khatulistiwa;Keraton Kadriah;Rumah Radakng
Singkawang|Vihara Tri Dharma Bumi Raya;Pantai Pasir Panjang
Tanjung Puting|Susur Sungai Sekonyer;Camp Leakey
Banjarmasin|Pasar Terapung Lok Baintan;Masjid Sultan Suriansyah;Menara Pandang
Balikpapan|Pantai Kemala;Bukit Bangkirai;Hutan Mangrove Margomulyo
Samarinda|Islamic Center Samarinda;Desa Budaya Pampang
Derawan|Pulau Derawan;Pulau Maratua;Danau ubur-ubur Kakaban;Pulau Sangalaki
Makassar|Pantai Losari;Benteng Rotterdam;Rammang-Rammang;Bantimurung;Pulau Samalona
Tana Toraja|Kete Kesu;Londa;Lemo;Buntu Burake;Batutumonga
Tanjung Bira|Pantai Bira;Pantai Apparalang;Pembuatan kapal pinisi Tana Beru
Wakatobi|Pulau Hoga;Pulau Tomia;Snorkeling
Togean|Pulau Kadidiri;Danau ubur-ubur;Snorkeling
Gorontalo|Hiu paus Botubarani;Pantai Olele;Benteng Otanaha
Manado|Taman Laut Bunaken;Danau Linow;Danau Tondano;Bukit Kasih
Bunaken|Snorkeling di Bunaken;Pulau Siladen;Pulau Manado Tua
Ambon|Pantai Natsepa;Pintu Kota;Gong Perdamaian Dunia;Pantai Liang
Banda Neira|Benteng Belgica;Gunung Api Banda;Rumah Pengasingan Bung Hatta;Pulau Hatta
Ternate|Benteng Tolukko;Danau Tolire;Batu Angus;Pulau Maitara
Raja Ampat|Piaynemo;Wayag;Desa Arborek;Telaga Bintang;Pasir Timbul
Jayapura|Danau Sentani;Pantai Base G
Wamena|Lembah Baliem;Danau Habema
Singapura|Merlion Park;Gardens by the Bay;Pulau Sentosa;Universal Studios;Singapore Zoo;Chinatown
Kuala Lumpur|Menara Kembar Petronas;Batu Caves;Bukit Bintang;Pasar Seni;Genting Highlands
Penang|George Town;Bukit Bendera;Kek Lok Si;Chew Jetty
Kota Kinabalu|Taman Kinabalu;Pulau Sapi;Masjid Bandaraya
Bangkok|Grand Palace;Wat Arun;Wat Pho;Pasar Chatuchak;Khao San Road
Phuket|Pantai Patong;Big Buddha;Kepulauan Phi Phi;Old Phuket Town;Teluk Phang Nga
Chiang Mai|Doi Suthep;Kota tua;Doi Inthanon;Sunday Walking Street
Hanoi|Danau Hoan Kiem;Old Quarter;Temple of Literature;Teluk Ha Long
Da Nang|Golden Bridge Ba Na Hills;Marble Mountains;Hoi An;Pantai My Khe;Jembatan Naga
Ho Chi Minh|Terowongan Cu Chi;Pasar Ben Thanh;War Remnants Museum;Delta Mekong
Siem Reap|Angkor Wat;Bayon;Ta Prohm;Danau Tonle Sap
Manila|Intramuros;Rizal Park;Gereja San Agustin
Hong Kong|Victoria Peak;Star Ferry;Disneyland;Tian Tan Buddha;Temple Street
Taipei|Taipei 101;Jiufen;Pasar malam Shilin;Chiang Kai-shek Memorial Hall
Seoul|Istana Gyeongbokgung;Bukchon Hanok Village;N Seoul Tower;Myeongdong;Pulau Nami
Busan|Gamcheon Culture Village;Pantai Haeundae;Haedong Yonggungsa;Pasar Jagalchi
Jeju|Hallasan;Seongsan Ilchulbong;Gua Manjanggul
Tokyo|Senso-ji;Shibuya Crossing;Tokyo Skytree;Meiji Jingu;Akihabara;Tokyo Disneyland
Kyoto|Fushimi Inari;Kinkaku-ji;Arashiyama;Kiyomizu-dera;Gion
Osaka|Kastil Osaka;Dotonbori;Universal Studios Japan;Taman Nara
Sapporo|Odori Park;Otaru;Gunung Moiwa;Jozankei
Beijing|Tembok Besar;Kota Terlarang;Temple of Heaven;Summer Palace
Shanghai|The Bund;Yu Garden;Shanghai Tower;Disneyland
Makkah|Masjidil Haram;Jabal Nur;Jabal Rahmah;Mina;Masjid Aisyah Tan'im
Madinah|Masjid Nabawi;Raudhah;Masjid Quba;Jabal Uhud;Masjid Qiblatain
Jeddah|Al-Balad;Corniche;Masjid Terapung
Dubai|Burj Khalifa;Dubai Mall;Palm Jumeirah;Museum of the Future;Safari gurun
Doha|Museum of Islamic Art;Souq Waqif;The Pearl
Istanbul|Hagia Sophia;Masjid Biru;Istana Topkapi;Grand Bazaar;Selat Bosphorus;Menara Galata
Kapadokia|Balon udara;Museum Terbuka Goreme;Kota bawah tanah Derinkuyu;Uchisar
Kairo|Piramida Giza;Museum Mesir;Khan el-Khalili;Masjid Al-Azhar
Paris|Menara Eiffel;Museum Louvre;Arc de Triomphe;Montmartre;Istana Versailles
London|Tower Bridge;Big Ben;British Museum;Istana Buckingham;London Eye
Amsterdam|Rijksmuseum;Rumah Anne Frank;Naik perahu di kanal;Zaanse Schans
Roma|Colosseum;Fontana di Trevi;Vatikan;Pantheon
Venesia|Piazza San Marco;Jembatan Rialto;Pulau Burano;Grand Canal
Barcelona|Sagrada Familia;Park Guell;La Rambla;Casa Batllo
Zurich|Danau Zurich;Kota tua;Air Terjun Rhine;Uetliberg
Interlaken|Jungfraujoch;Harder Kulm;Lauterbrunnen;Grindelwald;Danau Brienz
Praha|Jembatan Charles;Kastil Praha;Old Town Square
Berlin|Gerbang Brandenburg;Reichstag;East Side Gallery;Museum Island
Sydney|Opera House;Harbour Bridge;Pantai Bondi;Blue Mountains;Taronga Zoo
Melbourne|Great Ocean Road;Federation Square;Queen Victoria Market;Phillip Island
Perth|Kings Park;Pulau Rottnest;Fremantle;The Pinnacles
Auckland|Sky Tower;Pulau Waiheke;Hobbiton;Mount Eden
New York|Times Square;Patung Liberty;Central Park;Brooklyn Bridge;Empire State Building
Los Angeles|Hollywood Walk of Fame;Griffith Observatory;Santa Monica Pier;Universal Studios
New Delhi|Qutub Minar;Red Fort;India Gate;Makam Humayun;Jama Masjid
Agra|Taj Mahal;Agra Fort;Fatehpur Sikri
Kathmandu|Swayambhunath;Boudhanath;Durbar Square
Male|Hulhumale;Snorkeling;Masjid Sultan''';
final _peta = {for (final b in _ide.split('\n')) if (b.contains('|')) b.split('|')[0].toLowerCase(): b.split('|')[1].split(';')};

/// Ide tempat untuk sebuah [tujuan]: dari nama kotanya dulu, lalu provinsi atau negaranya. Yang sudah ada di [sudah] tidak diulang.
List<String> ideTempat(String tujuan, List<Kota> kota, {Iterable<String> sudah = const []}) {
  final n = tujuan.toLowerCase().trim(); if (n.length < 3) return const [];
  final k = kota.where((k) => k.nama.toLowerCase() == n).firstOrNull ?? kota.where((k) => n.contains(k.nama.toLowerCase())).firstOrNull, w = k?.wilayah.toLowerCase(), ada = sudah.map((x) => x.toLowerCase()).toList();
  final semua = <String>{for (final e in _peta.entries) if (n.contains(e.key)) ...e.value, if (n.contains('lombok')) ...?_peta['ntb'], ...?_peta[w], if (k == null || !_peta.containsKey(k.nama.toLowerCase())) for (final x in kota) if (x.wilayah.toLowerCase() == (w ?? n)) ...?_peta[x.nama.toLowerCase()]};
  return [for (final x in semua) if (!ada.any((a) => a.contains(x.toLowerCase()))) x].take(12).toList();
}
