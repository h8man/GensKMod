
-- Merge two 16-bit RGB565 BMP images. Pixels matching MagicNumber in image 2
-- leave the corresponding image 1 pixel unchanged.
-- Configure these globals before running the script.
InputImage1Path = "PlaneA98.bmp"
InputImage2Path = "PlaneA.bmp"
OutputImagePath = "MergedA.bmp"
MagicNumber = nil

local function logProgress(stage, completed, total)
  local barWidth = 20
  local filled = math.floor(completed * barWidth / total)
  local bar = string.rep("#", filled) .. string.rep("-", barWidth - filled)
  local percent = math.floor(completed * 100 / total)
  kmod.clearlog()
  kmod.log(string.format("%s [%s] %3d%% (%d/%d)", stage, bar, percent, completed, total))
end

local function readFile(path)
  local file, err = io.open(path, "rb")
  if not file then
	error(string.format("Unable to open input file '%s': %s", path, err), 0)
  end

  local data, readError = file:read("*a")
  local closed, closeError = file:close()
  if not data then
	error(string.format("Unable to read input file '%s': %s", path, readError), 0)
  end
  if not closed then
	error(string.format("Unable to close input file '%s': %s", path, closeError), 0)
  end

  return data
end

local function writeFile(path, data)
  local file, err = io.open(path, "wb")
  if not file then
	error(string.format("Unable to open output file '%s': %s", path, err), 0)
  end

  local written, writeError = file:write(data)
  if not written then
	file:close()
	error(string.format("Unable to write output file '%s': %s", path, writeError), 0)
  end

  local closed, closeError = file:close()
  if not closed then
	error(string.format("Unable to close output file '%s': %s", path, closeError), 0)
  end
end

local function parseBmp565(data, path)
  if #data < 54 or data:sub(1, 2) ~= "BM" then
	error(string.format("Input '%s' is not a valid BMP file", path), 0)
  end

  local pixelOffset = string.unpack("<I4", data, 11)
  local dibSize = string.unpack("<I4", data, 15)
  if dibSize < 40 or #data < 14 + dibSize then
	error(string.format("Input '%s' has an unsupported BMP header", path), 0)
  end

  local width = string.unpack("<i4", data, 19)
  local signedHeight = string.unpack("<i4", data, 23)
  local planes = string.unpack("<I2", data, 27)
  local bitCount = string.unpack("<I2", data, 29)
  local compression = string.unpack("<I4", data, 31)
  local height = math.abs(signedHeight)

  if width <= 0 or height == 0 or planes ~= 1 or bitCount ~= 16 or compression ~= 3 then
	error(string.format("Input '%s' must be a 16-bit BI_BITFIELDS BMP", path), 0)
  end

  local masksOffset = dibSize >= 52 and 55 or 15 + dibSize
  if #data < masksOffset + 11 then
	error(string.format("Input '%s' is missing RGB565 color masks", path), 0)
  end

  local redMask = string.unpack("<I4", data, masksOffset)
  local greenMask = string.unpack("<I4", data, masksOffset + 4)
  local blueMask = string.unpack("<I4", data, masksOffset + 8)
  if redMask ~= 0xF800 or greenMask ~= 0x07E0 or blueMask ~= 0x001F then
	error(string.format("Input '%s' is not RGB565", path), 0)
  end

  local rowStride = math.floor((width * 2 + 3) / 4) * 4
  local minimumPixelOffset = math.max(14 + dibSize, masksOffset + 11)
  if pixelOffset < minimumPixelOffset or pixelOffset + rowStride * height > #data then
	error(string.format("Input '%s' has an incomplete pixel array", path), 0)
  end

  return {
	data = data,
	width = width,
	height = height,
	topDown = signedHeight < 0,
	pixelOffset = pixelOffset,
	rowStride = rowStride
  }
end

local function readPixel(image, x, topY)
  local fileRow = image.topDown and topY or (image.height - topY - 1)
  local offset = image.pixelOffset + fileRow * image.rowStride + x * 2 + 1
  return string.unpack("<I2", image.data, offset)
end

local function mergeBmp565(leftImage, rightImage, keyMask)
  if leftImage.width ~= rightImage.width or leftImage.height ~= rightImage.height then
	error("Input BMP images must have identical dimensions", 0)
  end

  local width = leftImage.width
  local height = leftImage.height
  local rowPadding = (4 - (width * 2) % 4) % 4
  local imageSize = (width * 2 + rowPadding) * height
  local pixelOffset = 66
  local chunks = {
	string.pack("<c2I4I2I2I4", "BM", pixelOffset + imageSize, 0, 0, pixelOffset),
	string.pack("<I4i4i4I2I2I4I4i4i4I4I4", 40, width, height, 1, 16, 3, imageSize, 2835, 2835, 0, 0),
	string.pack("<I4I4I4", 0xF800, 0x07E0, 0x001F)
  }

  local progressStep = math.max(1, math.ceil(height / 20))
  logProgress("Merge BMP", 0, height)
  for fileRow = 0, height - 1 do
	local topY = height - fileRow - 1
	local row = {}
	for x = 0, width - 1 do
	  local rightPixel = readPixel(rightImage, x, topY)
	  local color = rightPixel == MagicNumber and readPixel(leftImage, x, topY) or rightPixel
	  row[x + 1] = string.pack("<I2", color)
	end
	chunks[#chunks + 1] = table.concat(row) .. string.rep("\0", rowPadding)

	local completed = fileRow + 1
	if completed % progressStep == 0 or completed == height then
	  logProgress("Merge BMP", completed, height)
	end
  end

  return table.concat(chunks)
end

local leftImage = parseBmp565(readFile(InputImage1Path), InputImage1Path)
local rightImage = parseBmp565(readFile(InputImage2Path), InputImage2Path)
if MagicNumber == nil then
  MagicNumber = readPixel(leftImage, 0, 0)
end
if MagicNumber < 0 or MagicNumber > 0xFFFF or MagicNumber % 1 ~= 0 then
  error("MagicNumber must be a 16-bit unsigned integer", 0)
end

local mergedImage = mergeBmp565(leftImage, rightImage, MagicNumber)
writeFile(OutputImagePath, mergedImage)
kmod.log("Merged BMP 565 written to " .. OutputImagePath)
