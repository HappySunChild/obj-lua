---@param str string
---@param seperator string
---@return string[]
local function string_split(str, seperator)
	local tokens = {}

	for t in string.gmatch(str, string.format("[^%s]+", seperator)) do
		table.insert(tokens, t)
	end

	return tokens
end

---@class obj.FaceVertex
---@field vert_index number Index of geometric vertex
---@field texture_coord_index number? Index of vertex texture coordinates
---@field norm_index number? Index of vertex normal

---@alias obj.Face obj.FaceVertex[]

---@class obj.RawParsedObj
---@field verts { x: number, y: number, z: number, w: number }[] Geometric vertices
---@field norms { x: number, y: number, z: number}[] Vertex normals
---@field texture_coords { u: number, v: number, w: number }[] Texture coordinates
---@field faces obj.Face[] Polygonal faces

---Parses a Wavefront `.obj` file as a list of lines and returns a [ParsedObj](lua://obj.ParsedObj) containing information about the 3D model.
---@param lines string[]
---@return obj.RawParsedObj parsed_obj
local function parse(lines)
	local verts = {}
	local norms = {}
	local texture_coords = {}
	local faces = {}

	for _, line in ipairs(lines) do
		local args = string_split(line, "%s+")
		local name = args[1]

		if name == "v" then -- geometric vertices
			table.insert(verts, {
				x = tonumber(args[2]),
				y = tonumber(args[3]),
				z = tonumber(args[4]),
				w = tonumber(args[5]) or 1,
			})
		elseif name == "vt" then -- texture coordinates
			table.insert(texture_coords, {
				u = tonumber(args[2]),
				v = 1 - tonumber(args[3]),
				w = tonumber(args[4]) or 1,
			})
		elseif name == "vn" then -- vertex normals
			table.insert(norms, {
				x = tonumber(args[2]),
				y = tonumber(args[3]),
				z = tonumber(args[4]),
			})
		elseif name == "f" then -- polygonal faces
			local face = {}

			for i = 2, #args do
				local vert_args = string_split(args[i], "/")

				table.insert(face, {
					vert_index = tonumber(vert_args[1]),
					texture_coord_index = tonumber(vert_args[2]),
					norm_index = tonumber(vert_args[3]),
				})
			end

			table.insert(faces, face)
		end
	end

	return {
		verts = verts,
		texture_coords = texture_coords,
		norms = norms,
		faces = faces,
	}
end

---Loads and parses a Wavefront `.obj` file with the specified path.
---@param path string
---@return obj.RawParsedObj parsed_obj
local function load(path)
	local lines = {}

	for line in io.lines(path) do
		table.insert(lines, line)
	end

	return parse(lines)
end

---Converts all polygonal faces that aren't triangles into triangles using fan triangulation .
---
---This method modifies the given parsed object in place. It does not construct a new parsed object.
---@param obj obj.RawParsedObj
---@return obj.RawParsedObj
local function normalize_triangle_faces(obj)
	local triangle_normalized_faces = {}

	for _, face_vertices in ipairs(obj.faces) do
		if #face_vertices > 3 then
			for ind = 2, #face_vertices - 1 do
				table.insert(
					triangle_normalized_faces,
					{ face_vertices[1], face_vertices[ind], face_vertices[ind + 1] }
				)
			end
		else
			table.insert(triangle_normalized_faces, face_vertices)
		end
	end

	obj.faces = triangle_normalized_faces

	return obj
end

return {
	parse = parse,
	load = load,

	normalize_triangle_faces = normalize_triangle_faces,
}
