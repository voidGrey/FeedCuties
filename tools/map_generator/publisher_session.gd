extends RefCounted

const PATH := "user://fc-publisher.dpapi"
const POWERSHELL := "/System32/WindowsPowerShell/v1.0/powershell.exe"


static func supported() -> bool:
	return OS.get_name() == "Windows" and FileAccess.file_exists(OS.get_environment("SystemRoot") + POWERSHELL)


# DPAPI geçerli Windows hesabını kullanır. Gizli değer komut satırına girmez.
static func _convert(value: String, protect: bool) -> String:
	if not supported() or value.is_empty() or "\n" in value or "\r" in value:
		return ""
	var script := """
	$ErrorActionPreference='Stop'
	Add-Type -AssemblyName System.Security
	$v=[Console]::ReadLine()
	$scope=[Security.Cryptography.DataProtectionScope]::CurrentUser
	"""
	if protect:
		script += """
		$bytes=[Security.Cryptography.ProtectedData]::Protect([Text.Encoding]::UTF8.GetBytes($v),$null,$scope)
		[Console]::WriteLine([Convert]::ToBase64String($bytes))
		"""
	else:
		script += """
		$bytes=[Security.Cryptography.ProtectedData]::Unprotect([Convert]::FromBase64String($v),$null,$scope)
		[Console]::WriteLine([Text.Encoding]::UTF8.GetString($bytes))
		"""
	var process := OS.execute_with_pipe(OS.get_environment("SystemRoot") + POWERSHELL,
		["-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-Command", script])
	if process.is_empty():
		return ""
	var pipe: FileAccess = process.stdio
	pipe.store_line(value)
	return pipe.get_line().strip_edges()


static func read_token() -> String:
	if not FileAccess.file_exists(PATH):
		return ""
	return _convert(FileAccess.get_file_as_string(PATH), false)


static func save_token(value: String) -> bool:
	var encrypted := _convert(value, true)
	if encrypted.is_empty():
		return false
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(encrypted)
	file.flush()
	return file.get_error() == OK


static func forget() -> bool:
	return not FileAccess.file_exists(PATH) or DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH)) == OK
