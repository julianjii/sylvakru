import 'package:material_ui/material_ui.dart';
import 'package:mymusic/base/asset_images.dart';
import 'package:mymusic/base/audio_handler.dart';
import 'package:mymusic/base/services/color_manager.dart';
import 'package:mymusic/base/app.dart';
import 'package:mymusic/base/widgets/buttons.dart';
import 'package:mymusic/base/widgets/cover_art_widget.dart';
import 'package:mymusic/base/utils/dynamic_lyrics_page_route.dart';
import 'package:mymusic/landscape_view/speaker.dart';
import 'package:mymusic/landscape_view/volume_bar.dart';
import 'package:mymusic/base/widgets/seekbar.dart';
import 'package:mymusic/layer/lyrics_page_layer.dart';
import 'package:mymusic/base/utils/metadata_utils.dart';
import 'package:smooth_corner/smooth_corner.dart';

class BottomControl extends StatelessWidget {
  const BottomControl({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: bottomColor.valueNotifier,
      builder: (context, value, child) {
        return Material(
          color: value,
          child: SizedBox(
            // 播放/暂停按钮 60 + 上下各 8 的内边距 = 76，桌面布局还要加上
            // 进度条 20 和下移的 6。
            height: 102,
            child: Row(
              children: [
                Expanded(flex: 2, child: currentSongTile(context)),

                if (isMobile) ...[
                  // 手机上按钮组比左右两块更需要宽度，五颗按钮至少要
                  // 5 * 48，按 2:2:2 分配时窄一些的横屏会挤不下。
                  Expanded(flex: 3, child: playControlsRow()),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: EdgeInsets.only(right: 20),
                      child: bottomSeekBar(),
                    ),
                  ),
                ] else ...[
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: .stretch,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(right: 20),
                          child: Transform.translate(
                            offset: Offset(0, 6),
                            child: bottomSeekBar(),
                          ),
                        ),
                        playControlsRow(),
                      ],
                    ),
                  ),
                  Expanded(flex: 2, child: otherControls()),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget currentSongTile(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: currentSongNotifier,
      builder: (_, currentSong, _) {
        return Theme(
          data: Theme.of(context).copyWith(
            highlightColor: Colors.transparent,
            splashColor: Colors.transparent,
            hoverColor: Colors.transparent,
          ),
          child: Material(
            color: Colors.transparent,
            shape: SmoothRectangleBorder(
              smoothness: 1,
              borderRadius: .all(.circular(10)),
            ),
            clipBehavior: .antiAlias,
            child: ListenableBuilder(
              listenable: Listenable.merge([currentSong?.updateNotifier]),
              builder: (context, _) {
                return ListTile(
                  leading: Hero(
                    tag: 'cover',
                    child: CoverArtWidget(
                      size: 50,
                      borderRadius: 5,
                      picture: currentSong?.picture,
                      useResize: false,
                    ),
                  ),
                  title: Text(
                    getTitle(currentSong),
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: currentSong != null
                      ? Text(
                          "${getArtist(currentSong)} - ${getAlbum(currentSong)}",
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13),
                        )
                      : null,
                  onTap: () {
                    if (playQueue.isEmpty) {
                      return;
                    }
                    Navigator.of(context, rootNavigator: true).push(
                      DynamicLyricsPageRoute(
                        pageBuilder: (_, _, _) => LyricsPageLayer(),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget bottomSeekBar() {
    return ValueListenableBuilder(
      valueListenable: currentSongNotifier,
      builder: (_, _, _) {
        return SeekBar(widgetHeight: 20, seekBarHeight: 10);
      },
    );
  }

  /// 播放控制按钮行。每颗 IconButton 左右各有 8 的内边距、并且至少占 48 宽，
  /// 固定尺寸在窄屏横屏时整行会溢出、把右侧的按钮挤出可视区域，所以按钮尺寸
  /// 按可用宽度收缩；万一还是放不下，再由 FittedBox 兜底等比缩小。
  Widget playControlsRow() {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 四个小按钮 + 放大 50% 的播放/暂停：4 * (s + 16) + 1.5 * s + 16。
        final small = ((constraints.maxWidth - 80) / 5.5)
            .clamp(32.0, 40.0)
            .toDouble();
        final large = small * 1.5;
        return FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              playModeButton(small),

              skip2PreviousButton(small),

              playOrPauseButton(large),

              skip2NextButton(small),

              showPlayQueueButton(small),
            ],
          ),
        );
      },
    );
  }

  Widget otherControls() {
    return Row(
      children: [
        Spacer(),
        ValueListenableBuilder(
          valueListenable: iconColor.valueNotifier,
          builder: (context, value, child) {
            return _VolumePopover(color: value);
          },
        ),
        SizedBox(width: 30),
      ],
    );
  }
}

class _VolumePopover extends StatelessWidget {
  const _VolumePopover({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: currentSongNotifier,
      builder: (context, _, _) {
        return MenuAnchor(
          style: MenuStyle(
            backgroundColor: WidgetStatePropertyAll(
              Color.alphaBlend(
                colorManager.getSpecificMenuColor(),
                colorManager.getSpecificBgBaseColor(),
              ),
            ),
            padding: WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
            shape: WidgetStatePropertyAll(
              SmoothRectangleBorder(
                smoothness: 1,
                borderRadius: .circular(10),
              ),
            ),
            elevation: WidgetStatePropertyAll(6),
          ),
          builder: (context, controller, child) {
            return IconButton(
              color: color,
              icon: ValueListenableBuilder(
                valueListenable: volumeNotifier,
                builder: (_, volume, _) {
                  return ImageIcon(
                    volume == 0 ? speakerOffImage : speakerImage,
                    size: 32,
                  );
                },
              ),
              onPressed: () {
                if (controller.isOpen) {
                  controller.close();
                } else {
                  controller.open();
                }
              },
            );
          },
          menuChildren: [
            SizedBox(
              width: 200,
              height: 48,
              child: Row(
                children: [
                  Speaker(color: color),
                  Expanded(
                    child: ValueListenableBuilder(
                      valueListenable: volumeBarColor.valueNotifier,
                      builder: (context, value, child) {
                        return VolumeBar(activeColor: value);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
