import MySQLdb
import sys
import requests
import ev

# playlistItems.list で動画IDを列挙する版 (pytube の代替)
# 消費quota: 50動画あたり1unit。差分検出後の変更プレイリストのみ実行される
playlist_id = str(sys.argv[1])
api_key = ev.youtubev3_apikey

ins_playlist = []
token = None
while True:
    params = {
        "part": "contentDetails",
        "playlistId": playlist_id,
        "maxResults": 50,
        "key": api_key,
        "fields": "items(contentDetails/videoId),nextPageToken",
    }
    if token:
        params["pageToken"] = token
    r = requests.get("https://www.googleapis.com/youtube/v3/playlistItems", params=params, timeout=30)
    j = r.json()
    if "error" in j:
        sys.exit("playlistItems error: " + str(j["error"].get("code")) + " " + str(j["error"].get("message")))
    ins_playlist.extend(
        it["contentDetails"]["videoId"]
        for it in j.get("items", [])
        if it.get("contentDetails", {}).get("videoId")
    )
    token = j.get("nextPageToken")
    if not token:
        break

connection = MySQLdb.connect(host=ev.mysql_host, user=ev.mysql_user, passwd=ev.mysql_ps, db="vsong")
cur = connection.cursor()
cur.executemany("INSERT INTO vsong.tmp_vid (videoid) VALUES (%s)", [(v,) for v in ins_playlist])
connection.commit()
cur.close()
connection.close()
