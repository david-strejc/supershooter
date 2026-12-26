extends Node

const KEY = preload("release_key.gd").PUBLIC_KEY
var build = 0
var notice = "":
	get:
		return tr("Build %d is out · press U to download") % build if build else notice
# Download page of a newer build on platforms that cannot replace themselves; U opens it from the menus.
var page = ""
var client = HTTPRequest.new()

func check(server):
	add_child(client)
	if not OS.has_feature("template"):
		return
	var current = int(ProjectSettings.get_setting("application/config/version","0"))
	if OS.get_name()=="Linux":
		sync_release(server,OS.get_executable_path(),current,KEY)
	else:
		announce(server,current,KEY)

# The signed manifest of a build newer than current, or null.
func newer_release(server,current,key):
	client.max_redirects = 0
	client.timeout = 12
	client.body_size_limit = 4096
	client.download_file = ""
	if client.request(server+"/api/release")!=OK:
		return null
	var response = await client.request_completed
	if response[0]!=HTTPRequest.RESULT_SUCCESS or response[1]!=200:
		return null
	var release = JSON.parse_string(response[3].get_string_from_utf8())
	return release if trusted(release,key,current) else null

# Windows and macOS builds cannot swap their own executable or app bundle, so they announce the new build.
func announce(server,current,key):
	var release = await newer_release(server,current,key)
	if release:
		page = server+"/dead-letter"
		build = int(release.version)

func sync_release(server,path,current,key):
	var release = await newer_release(server,current,key)
	if not release:
		return
	var staged = path+".new"
	notice = "Downloading signed update…"
	client.download_file = staged
	client.timeout = 180
	client.body_size_limit = int(release.bytes)
	if client.request(server+"/api/linux/"+str(int(release.version)))==OK:
		var response = await client.request_completed
		if response[0]==HTTPRequest.RESULT_SUCCESS and response[1]==200 and install(path,release):
			notice = "Update installed · restart to play"
			return
	notice = "Update failed · retry on next launch"

static func trusted(data,key_pem,current):
	if not data is Dictionary or not data.get("sha256") is String or not data.get("signature") is String:
		return false
	if typeof(data.get("version")) not in [TYPE_FLOAT,TYPE_INT] or typeof(data.get("bytes")) not in [TYPE_FLOAT,TYPE_INT]:
		return false
	if data.version<=current or data.version!=int(data.version) or data.bytes<=0 or data.bytes>250000000 or data.sha256.length()!=64:
		return false
	var key = CryptoKey.new()
	if key.load_from_string(key_pem,true)!=OK:
		return false
	var digest = ("%d:%s" % [int(data.version),data.sha256]).sha256_buffer()
	return Crypto.new().verify(HashingContext.HASH_SHA256,digest,Marshalls.base64_to_raw(data.signature),key)

static func install(path,release):
	var staged = path+".new"
	if FileAccess.get_sha256(staged)!=release.sha256:
		return false
	if FileAccess.set_unix_permissions(staged,493)!=OK:
		return false
	if DirAccess.copy_absolute(path,path+".previous",493)!=OK:
		return false
	return DirAccess.rename_absolute(staged,path)==OK
