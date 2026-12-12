# WoW Chat Copy & Links, Long Chats History, Chats Filtres

**Version:** 1.2.0  
**Game:** World of Warcraft: Epoch Reborn
**Client:** 3.3.5a 
**Language:** English  

## Screenshots

| Main Window | Chat Filters |
|:---:|:---:|
| <a href="Screenshots/1.jpg"><img src="Screenshots/MainWindow.png" width="400"></a> | <a href="Screenshots/2.jpg"><img src="Screenshots/2.jpg" width="400"></a> |

*Click on any screenshot to view it in full size.*

## Description

WoW Chat Copy & Links is a lightweight chat enhancement addon
for World of Warcraft 3.3.5a.

The addon allows players to copy chat messages, extract web
links, search recent messages, interact with player names,
and filter unwanted messages directly in the standard game chat.

No server-side modifications are required.

## Features

### Chat Copy & Web Links

- `[C]` — Copy chat messages.
- `[L]` — Copy detected web links.
- Independent enable/disable options for both buttons.
- Custom button colors with a selection of 20 colors.
- Automatic detection of web links with or without HTTP/HTTPS.
- Support for domain names and Discord invitation links.

### Supported Chat Channels

| Channel | Command |
|---------|---------|
| Say | /s |
| Yell | /y |
| Party | /p |
| Raid | /raid |
| Battleground | /bg |
| Guild | /g |
| Whisper | /w |
| General and Custom Channels | /1 - /7 |
| System Messages | System |

### Recent Messages

- Configurable message history from 100 to 2,000 messages.
- Default history limit: 500 messages.
- Search by keywords, player names, and channels.
- Automatic search results filtering.
- Channel-specific message colors.
- Custom message fonts and font sizes.
- Clickable player names.
- Player selection and highlighting.
- Quick access to private messages.
- Copy player names.
- Find messages from a selected player.
- Copy individual messages and web links.

### Chat Filters

A separate configuration window allows players to hide
unwanted messages directly in the standard game chat.

#### Supported Filter Channels

| Channel | Starts With | Contains | Hide All |
|---------|:-----------:|:--------:|:--------:|
| System | Yes | Yes | Yes |
| Guild | Yes | Yes | Yes |
| World | Yes | Yes | Yes |
| Say | Yes | Yes | Yes |
| Yell | Yes | Yes | Yes |

#### Filtering Options

- Global filter enable/disable option.
- Independent settings for each supported channel.
- Filter messages beginning with specific words or phrases.
- Filter messages containing specific words or phrases.
- Hide all messages from selected channels.
- Optional case-sensitive filtering.
- Multiple filtering rules, one per line.
- Blocked message counters.
- Optional storage of filtered messages in Recent Messages.
- Automatic World channel detection by channel name.
- Saved filtering rules between game sessions.

#### Filter Example

Starts With:

    WTS
    WTB
    You have learned

Contains:

    Boost
    GDKP
    Spam

Messages matching enabled filtering rules will be hidden
from the standard game chat.

### User Interface

- Movable and resizable main window.
- Adjustable black background opacity.
- Customizable message fonts and font sizes.
- Movable minimap icon.
- Semi-transparent `[F]` button near the game chat.
- Separate Chat Filters configuration window.
- Saved window positions and settings.
- English user interface.

## Slash Commands

| Command | Description |
|---------|-------------|
| /chatcopy | Open the main addon window |
| /ccl | Open the main addon window |
| /cclfilter | Open the Chat Filters window |

## How to Use

1. Click the minimap icon or type `/chatcopy`.
2. Click `[C]` next to a chat message to copy its text.
3. Click `[L]` to copy a detected web link.
4. Press `Ctrl+C` to copy the selected text.
5. Use Recent Messages to search chat history.
6. Select a player name to access player interaction options.
7. Click `[F]` near the game chat to configure chat filters.

## Installation

1. Download the latest release.
2. Extract the archive.
3. Copy the `WoWChatCopyLinks` folder into:

       World of Warcraft/Interface/AddOns/

4. Restart the game.
5. Enable WoW Chat Copy & Links in the AddOns menu.

## Compatibility

- World of Warcraft 3.3.5a (12340)
- TrinityCore 3.3.5
- Standard WotLK client
- No additional libraries required
- No server-side modifications required

## Limitations

- Due to WoW API restrictions, the addon cannot copy text
  directly to the operating system clipboard.
- Web links must be copied manually using Ctrl+C.
- Web browsers cannot be opened directly from the addon.
- Recent message history is limited to the current game session.
- System message filtering currently supports CHAT_MSG_SYSTEM.
  Other system notification categories may not be filtered.

## Changelog

### v1.2.0 - Chat Filter Update

- Added a separate Chat Filters configuration window.
- Added System, Guild, World, Say, and Yell filters.
- Added Starts With and Contains filtering rules.
- Added independent channel filtering settings.
- Added blocked message counters.
- Added a semi-transparent chat filter button.
- Added the /cclfilter command.
- Added persistent filtering settings.
- Added System and Yell message history support.

### v1.1.13 - Recent Messages Hotfix

- Fixed message row initialization.
- Fixed clickable player names.
- Fixed font-related Lua errors.
- Improved Recent Messages stability.

### v1.1.0 - v1.1.12

- Added chat copy and web link buttons.
- Added customizable button colors.
- Expanded supported chat channels.
- Added searchable message history.
- Added player interaction options.
- Added resizable windows.
- Added font and background customization.
- Various interface improvements and bug fixes.

### v1.0.0 - Initial Release

- Chat message copying.
- Web link detection.
- Recent message history.
- Minimap icon.

## Development Status

Active development.

## Disclaimer

This is an unofficial World of Warcraft addon.
It is not affiliated with Blizzard Entertainment.
