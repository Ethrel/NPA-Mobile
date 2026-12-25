@rem Makes the Android launcher icons from assets\logo.png. Needs ImageMagick.
@rem Run it from this folder.
@set res=..\android\app\src\main\res
magick ..\assets\logo.png -resize 192x %res%\mipmap-xxxhdpi\logo.png
magick ..\assets\logo.png -resize 144x %res%\mipmap-xxhdpi\logo.png
magick ..\assets\logo.png -resize 96x %res%\mipmap-xhdpi\logo.png
magick ..\assets\logo.png -resize 72x %res%\mipmap-hdpi\logo.png
magick ..\assets\logo.png -resize 48x %res%\mipmap-mdpi\logo.png
