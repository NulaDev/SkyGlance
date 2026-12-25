# SkyGlance Weather

A compact weather widget for KDE Plasma 6, for the desktop or the panel, using data from [Open-Meteo](https://open-meteo.com/).

<img src="screenshots/SkyGlance.png" alt="SkyGlance screenshot" width="440">

## Features

- Current weather, with humidity, wind, pressure, UV, air quality, pollen and more
- Hourly forecast and up to several days ahead
- Sun and moon display with sunrise, sunset and moon phase
- Choose which values the panel shows
- Celsius or Fahrenheit
- Adjustable colors, transparency and layout; the text color can adapt to your wallpaper

## First use

Open the widget's settings, search for your city and pick it from the list.

## Privacy

No account or API key is needed. The city you search for, and then its coordinates, are sent to Open-Meteo to get the weather. SkyGlance doesn't detect your location by itself.

## Install

You need KDE Plasma 6.

```sh
git clone https://github.com/NulaDev/SkyGlance.git
cd SkyGlance
kpackagetool6 --type Plasma/Applet --install package
```

Then right-click your panel or desktop, choose **Add or Manage Widgets…**, and search for **SkyGlance**.

To update, run `git pull`, then the same command with `--upgrade` instead of `--install`, and log out and back in.

To remove it:

```sh
kpackagetool6 --type Plasma/Applet --remove io.github.nuladev.skyglance
```

## License

GPL-3.0-only. See [LICENSE](LICENSE). Weather data by [Open-Meteo.com](https://open-meteo.com/), under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
