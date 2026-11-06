from ytmusicapi import YTMusic

ytmusic = YTMusic()
def search_music(music_name:str):
    sp_result = {}
    yt_result = None
    try:
        yt_result = ytmusic.search(query=music_name,limit=1)[0]
    except:
        yt_result = {}
    try:
        song_name_sp = sp_result["tracks"]["items"][0]["name"]
    except:
        song_name_sp = "faul"
    try:
        song_name_yt = yt_result["title"]
    except:
        song_name_yt = "faul"
    try:
        at_name = yt_result["artists"][0]["name"]
    except:
        at_name = "faul"
    try:
        spid = sp_result["tracks"]["items"][0]["id"]
    except:
        spid = "faul"
    try:
        ytid = yt_result["videoId"]
    except:
        ytid = "faul"
    music_data = [song_name_sp,song_name_yt,at_name,spid,ytid]
    return music_data
