--!strict
-- Event kartu yang bisa muncul di semua kawasan. Data saja; aturannya di Rules/Event.
-- `weight` 0 = hanya muncul sebagai lanjutan. "{job}" diganti pekerjaan penghuni sasaran.
-- Angka yang tidak ada di GDD adalah titik awal balancing.

return {
	{
		id = "telat_bayar",
		title = "Telat Bayar",
		text = "{job} di kos lo belum setor sewa. Katanya gajian masih minggu depan.",
		weight = 10,
		cooldownDays = 5,
		requires = { tenant = true, troubled = true },
		choices = {
			{ label = "Kasih waktu", effects = { mood = 5 } },
			{ label = "Tagih keras", effects = { collect = "keras" } },
		},
	},
	{
		id = "teman_nginep",
		title = "Tamu Tak Diundang",
		text = "Teman si {job} sudah tiga malam numpang tidur diam-diam.",
		weight = 6,
		cooldownDays = 8,
		requires = { tenant = true, job = "Mahasiswa" },
		choices = {
			{ label = "Biarkan, listrik ditanggung", effects = { mood = 5, cash = -50_000 } },
			{ label = "Tegur", effects = { mood = -10 } },
			{ label = "Kenakan denda", effects = { cash = 100_000, mood = -15 } },
		},
	},
	{
		id = "tetangga_berisik",
		title = "Tetangga Berisik",
		text = "Karaoke jam sebelas malam dari kamar si {job}. Tetangga mulai gedor tembok.",
		weight = 8,
		cooldownDays = 6,
		requires = { tenant = true, trait = "Berisik" },
		choices = {
			{ label = "Tegur", effects = { mood = -5, moodOthers = 5 } },
			{ label = "Diamkan", effects = { moodOthers = -5 } },
		},
	},
	{
		id = "pungli",
		title = "Pungli Oknum",
		text = "Seorang oknum datang minta 'uang keamanan' untuk usaha lo.",
		weight = 4,
		cooldownDays = 15,
		requires = { business = true },
		choices = {
			{ label = "Bayar saja", effects = { cash = -2_000_000 } },
			{
				label = "Tolak",
				effects = {},
				risk = { chance = 0.5, effects = { closeBusiness = 3 } },
			},
			{
				label = "Lapor",
				effects = { reputation = 5 },
				followUp = { id = "oknum_balas", chance = 0.3 },
			},
		},
	},
	{
		id = "cinlok",
		title = "Cinlok Kos",
		text = "Dua penghuni makin sering masak mi berdua. Warga kos sudah heboh.",
		weight = 4,
		cooldownDays = 30,
		requires = { closeTenants = 2 },
		choices = {
			{ label = "Restui", effects = { moodClose = 10 } },
			{ label = "Larang", effects = { moodClose = -15 } },
		},
	},
	{
		id = "makelar_tanah",
		title = "Makelar Tanah",
		text = "Makelar menawarkan petak sebelah dengan potongan 20%. Katanya cuma hari ini.",
		weight = 3,
		cooldownDays = 20,
		requires = { level = 10, freeLand = true },
		choices = {
			{ label = "Beli petak", effects = { buyLand = 0.8 } },
			{ label = "Tolak halus", effects = {} },
		},
	},
	{
		id = "maling_motor",
		title = "Motor Hilang",
		text = "Motor si {job} raib dari parkiran. Kos lo belum punya satpam.",
		weight = 3,
		cooldownDays = 20,
		requires = { tenant = true, noStaff = "satpam" },
		choices = {
			{ label = "Ganti rugi", effects = { cash = -2_000_000 } },
			{ label = "Bukan urusan gue", effects = { reputation = -10 } },
		},
	},
	{
		id = "mati_listrik",
		title = "Mati Listrik",
		text = "Hujan deras, listrik padam, grup chat kos meledak.",
		weight = 6,
		cooldownDays = 10,
		requires = { tenant = true, rainy = true },
		choices = {
			{ label = "Sewa genset", effects = { cash = -500_000 } },
			{ label = "Tunggu saja", effects = { moodAll = -5 } },
		},
	},
	{
		id = "ultah",
		title = "Ada yang Ultah",
		text = "Hari ini si {job} ulang tahun dan tidak ada yang ingat.",
		weight = 5,
		cooldownDays = 10,
		requires = { tenant = true },
		choices = {
			{ label = "Belikan kue", effects = { cash = -100_000, closeness = 20 } },
			{ label = "Pura-pura lupa", effects = {} },
		},
	},
	{
		id = "bocor_atap",
		title = "Atap Bocor",
		text = "Air menetes pas di atas kasur. Ember sudah penuh dua kali.",
		weight = 6,
		cooldownDays = 12,
		requires = { rainy = true },
		choices = {
			{ label = "Perbaiki", effects = { cash = -1_000_000 } },
			{
				label = "Tunda",
				effects = { moodAll = -10 },
				followUp = { id = "atap_parah", chance = 0.5 },
			},
		},
	},
	{
		id = "got_mampet",
		title = "Got Mampet",
		text = "Bau got depan kos sampai ke kamar. Tidak ada yang mau turun tangan.",
		weight = 5,
		cooldownDays = 12,
		requires = { tenant = true, noStaff = "cleaning" },
		choices = {
			{ label = "Panggil tukang", effects = { cash = -300_000 } },
			{ label = "Biarkan", effects = { moodAll = -5 } },
		},
	},
	{
		id = "internet_lemot",
		title = "Butuh Internet",
		text = "Si {job} dikejar tenggat dan kos lo belum pasang WiFi.",
		weight = 5,
		cooldownDays = 10,
		requires = { tenant = true, job = "Freelancer", noStaff = "wifi" },
		choices = {
			{ label = "Belikan kuota", effects = { cash = -150_000, mood = 5 } },
			{ label = "Suruh sabar", effects = { mood = -10 } },
		},
	},
	{
		id = "gotong_royong",
		title = "Gotong Royong",
		text = "Warga gang kerja bakti Minggu pagi. Kos lo diajak.",
		weight = 4,
		cooldownDays = 15,
		requires = {},
		choices = {
			{
				label = "Sumbang konsumsi",
				effects = { cash = -250_000, reputation = 3, moodAll = 3 },
			},
			{ label = "Lewat dulu", effects = { reputation = -1 } },
		},
	},
	{
		id = "masak_malam",
		title = "Dapur Tengah Malam",
		text = "Wangi nasi goreng jam satu pagi. Pelakunya si {job}.",
		weight = 5,
		cooldownDays = 6,
		requires = { tenant = true },
		choices = {
			{ label = "Ikut icip", effects = { closeness = 10 } },
			{ label = "Tegur", effects = { mood = -5, moodOthers = 3 } },
		},
	},
	{
		id = "kucing_kos",
		title = "Kucing Selundupan",
		text = "Ada suara meong dari kamar si {job}. Dia mengelus dada, bukan kucingnya.",
		weight = 5,
		cooldownDays = 15,
		requires = { tenant = true },
		choices = {
			{ label = "Boleh dipelihara", effects = { mood = 10, moodOthers = -3 } },
			{ label = "Tidak boleh", effects = { mood = -10 } },
		},
	},

	-- Lanjutan
	{
		id = "oknum_balas",
		title = "Oknum Balik Lagi",
		text = "Yang kemarin dilaporkan datang lagi bawa wajah masam.",
		weight = 0,
		cooldownDays = 0,
		requires = {},
		choices = {
			{ label = "Kasih uang rokok", effects = { cash = -1_000_000 } },
			{ label = "Tetap tolak", effects = { reputation = -3 } },
		},
	},
	{
		id = "atap_parah",
		title = "Atap Jebol",
		text = "Bocor kecil kemarin sekarang jadi air terjun di lorong.",
		weight = 0,
		cooldownDays = 0,
		requires = {},
		choices = {
			{ label = "Perbaiki total", effects = { cash = -2_500_000 } },
			{ label = "Tampung pakai ember", effects = { moodAll = -15 } },
		},
	},
}
