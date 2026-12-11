--!strict
-- Skema profil (docs/GDD-Mekanik.md, "Data, save, anti-cheat"). Ubah skema = naikkan version + migrasi.

export type DistrictId = "denpasar" | "kuta" | "canggu" | "ubud" | "jimbaran"

export type Room = {
	id: string,
	facilities: { [string]: number },
	tenantId: string?,
}

export type Building = {
	id: string,
	type: "kos" | "apartemen",
	floors: number,
	rooms: { Room },
}

export type Tenant = {
	id: string,
	job: string,
	trait: string,
	budget: number,
	mood: number,
	closeness: number,
	debt: number,
	lateDays: number,
	lastCollect: number,
	lastChat: number?,
	broughtFriend: boolean?,
	missed: number?, -- berapa kali sewa harian tidak dibayar
}

export type Business = {
	id: string,
	level: number,
	readyDay: number,
}

export type Loan = {
	kind: "bank" | "pinjol",
	principal: number,
	monthsLeft: number,
}

export type PlayerData = {
	version: number,
	title: "Mami" | "Papi",
	kosName: string,
	district: DistrictId?,
	passportStamps: { string },
	cash: number,
	gems: number,
	reputation: number,
	level: number,
	xp: number,
	daysSinceClose: number, -- tanggal & musim bersama, lihat TimeService
	daysPlayed: number,
	closes: number,
	rentBox: number,
	monthIncome: number,
	nextTenantId: number,
	adDays: number,
	filter: number, -- 0 = mati
	closed: boolean, -- pendaftaran ditutup
	likes: { [string]: number }, -- userId -> hari nyata terakhir diberi like
	landSlots: number,
	buildings: { Building },
	tenants: { [string]: Tenant },
	businesses: { Business },
	loans: { Loan },
	staff: { [string]: boolean },
	negativeMonths: number,
	rebirths: number,
	musicOff: boolean,
	board: { score: number?, time: number? },
	lastOnline: number,
	stats: { totalEarned: number },
}

return nil
