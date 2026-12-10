--!strict
-- Pilih plot kosong di kawasan; kawasan lain hanya kalau pemain menyetujui cadangan.

local PlotAssign = {}

function PlotAssign.pick(
	plots: { { id: string, district: string } },
	occupied: { [string]: any },
	district: string,
	allowFallback: boolean
): string?
	local fallback: string? = nil
	for _, plot in plots do
		if not occupied[plot.id] then
			if plot.district == district then
				return plot.id
			end
			fallback = fallback or plot.id
		end
	end
	return if allowFallback then fallback else nil
end

return PlotAssign
