import oracle_vsong as ov
import sys

while True:
    try:
        nowcommand = sys.argv[2]
    except:
        nowcommand = input("vsong_maneger: ")
    if nowcommand=="exit":
        ov.conect_close()
        break
    elif nowcommand=="update_vdata":
        ov.update_videodata()
    elif nowcommand=="update_vlist":
        ov.correct_video_list()
        ov.make_api_latestmovie()
    elif nowcommand=="add_chdata":
        ov.add_ch_data()
    elif nowcommand=="add_gname":
        ov.add_groupe_name()
    elif nowcommand=="add_mdata":
        ov.add_music_data()
    elif nowcommand=="true_check":
        ov.true_check()
    elif nowcommand=="make_page":
        ov.v4chpage_all()
        ov.v4music_all()
        ov.makesitemap()
    elif nowcommand=="re_pic":
        ov.reloadpeople_picture()
    elif nowcommand=="repair_norm":
        ov.repair_music_name_normalization(apply=False)
    elif nowcommand=="repair_norm_apply":
        ov.repair_music_name_normalization(apply=True)
    elif nowcommand=="se_index":
        ov.make_search_index()
    elif nowcommand=="random_gen":
        ov.music_recommend_page()
        ov.channel_recommend_page()
        ov.make_music_top()
        ov.make_video_random()
    elif nowcommand=="hot":
        ov.todays_hot()
        ov.office_hot()
    elif nowcommand=="always_do":
        ov.correct_video_list()
        input("準備が完了したらキーを押してください")
        print("視聴回数データを追加しています")
        ov.update_videodata()
        print("メタデータを追加しています")
        ov.add_ch_data()
        ov.add_groupe_name()
        ov.add_music_data()
        ov.music_modify_update()
        ov.ch_modify_update()
        ov.yt_status_ex()
        print("データの整合性をチェックしています")
        ov.true_check()
    elif nowcommand=="always_do_server":
        ov.update_videodata()
        ov.add_ch_data()
        ov.add_groupe_name()
        ov.add_music_data()
        ov.music_modify_update()
        ov.ch_modify_update()
        ov.yt_status_ex()
        ov.igch_tig()
        ov.reload_pairlist_materialized()
        ov.true_check()
        ov.reloadpeople_picture()
        ov.make_search_index()
        ov.v4api_video()
        ov.v4api_ch()
        ov.v4api_music()
        ov.v4chpage_all()
        ov.v4music_all()
        ov.makesitemap()
        ov.music_recommend_page()
        ov.channel_recommend_page()
        ov.make_music_top()
        ov.make_video_random()
        ov.office_hot()
        ov.todays_hot()
        ov.ownerplaylist_recommend()
    elif nowcommand=="cplib":
        inpst = input("本当にライブラリデータを本番環境に反映してよろしいですか?(y/n)")
        if inpst=="y":
            ov.cp_lib()
            print("別途search.cppをg++等でコンパイルしてください")
    elif nowcommand=="pslib":
        inpst = input("本当に本番環境のライブラリデータを配布用ディレクトリに反映してよろしいですか?(y/n)")
        if inpst=="y":
            ov.ps_lib()
    elif nowcommand=="cphtml":
        inpst = input("本当に固定HTMLデータを本番環境に反映してよろしいですか?(y/n)")
        if inpst=="y":
            ov.cp_htm()
    elif nowcommand=="pshtml":
        inpst = input("本当に本番環境の固定HTMLデータを配布用ディレクトリに反映してよろしいですか?(y/n)")
        if inpst=="y":
            ov.ps_htm()
    elif nowcommand=="make_sitemap":
        ov.makesitemap()
    elif nowcommand=="reload_status":
        ov.music_modify_update()
        ov.ch_modify_update()
    elif nowcommand=="gn_slash":
        ov.groupname_slash()
    elif nowcommand=="remove_topic":
        ov.remove_topic()
    elif nowcommand=="reload_api":
        ov.v4api_video()
        ov.v4api_ch()
        ov.v4api_music()
        ov.make_api_latestmovie()
    elif nowcommand=="music_helper":
        ov.music_helper()
    elif nowcommand=="one":
        ov.open_not_entered()
    elif nowcommand=="igt":
        ov.igch_tig()
    elif nowcommand=="rematerialized":
        ov.reload_pairlist_materialized()
    elif nowcommand=="onech":
        ov.open_not_entered_ch()
    elif nowcommand=="owplrec":
        ov.ownerplaylist_recommend()
    elif nowcommand=="predct_chorus":
        ov.youtube_music_analyze()
    elif nowcommand=="healthcheck":
        print("healthcheck ok")
    else:
        print("exit:終了\nhelp:今のコマンド\nupdate_vdata:動画の統計情報を更新します\nupdate_vlist:プレイリストから最新の動画idを取得します\nadd_chdata:足りないチャンネルを取得します\
        \nadd_gname:足りないグループ名を追加します\nadd_mdata:足りない音楽データを追加します\ntrue_check:データが正常に登録されているか確認します\nmake_page:ページを生成します\
        \nre_pic:チャンネルの顔画像を更新します\nse_index:検索用索引を生成\nrandom_gen:おすすめデータ生成\nhot:人気動画ランキング生成\nmake_sitemap:サイトマップ生成\nreload_status:視聴できるかの状態を確認\
        \ngn_slash:スラッシュ入りのグループ名をメンバー名に変換します\nremove_topic:チャンネル名にトピックが入るのを除外\nmusic_helper:音楽名入力補助\nreload_api:apiを更新\nalways_do:定期的に実行するコマンドをまとめたもの\
        \nhealthcheck:DB接続と起動経路のみ確認\
        \npredct_chorus:サビ位置検知")
    print("\ntask finish!")
    try:
        if nowcommand==sys.argv[2]:
            ov.pro_log("log","cron-job-"+nowcommand,"","success finish!")
            ov.conect_close()
            break
    except:
        pass
