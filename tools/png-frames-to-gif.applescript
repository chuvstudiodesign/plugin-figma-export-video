on run
	set inputFolder to (choose folder with prompt "Escolha a pasta com os PNGs em ordem")
	set folderName to name of (info for inputFolder)
	set defaultName to my stripExtension(folderName) & ".gif"
	set outputFile to (choose file name with prompt "Escolha onde salvar o GIF" default name defaultName)
	my convertFolder(inputFolder, outputFile)
end run

on open droppedItems
	if (count of droppedItems) is 0 then
		return
	end if
	
	set firstItem to item 1 of droppedItems
	set itemIsFolder to folder of (info for firstItem)
	
	if itemIsFolder is false then
		display dialog "Arraste uma pasta com os PNGs, nao arquivos soltos." buttons {"OK"} default button "OK"
		return
	end if
	
	set folderName to name of (info for firstItem)
	set defaultName to my stripExtension(folderName) & ".gif"
	set outputFile to (choose file name with prompt "Escolha onde salvar o GIF" default name defaultName)
	my convertFolder(firstItem, outputFile)
end open

on convertFolder(inputFolder, outputFile)
	try
		set converterScript to POSIX path of (path to resource "convert-png-frames-to-gif.sh")
		set inputPath to POSIX path of inputFolder
		set outputPath to POSIX path of outputFile
		do shell script "chmod +x " & quoted form of converterScript
		do shell script quoted form of converterScript & space & quoted form of inputPath & space & quoted form of outputPath
		display dialog "GIF criado com sucesso." buttons {"OK"} default button "OK"
	on error errMsg number errNum
		display dialog "Falha ao criar GIF:" & return & errMsg buttons {"OK"} default button "OK"
	end try
end convertFolder

on stripExtension(fileName)
	if fileName contains "." then
		set AppleScript's text item delimiters to "."
		set nameParts to text items of fileName
		if (count of nameParts) > 1 then
			set stripped to (items 1 thru -2 of nameParts) as text
		else
			set stripped to fileName
		end if
		set AppleScript's text item delimiters to ""
		return stripped
	end if
	return fileName
end stripExtension
