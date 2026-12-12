import os

# ---- AndroidManifest ----
m = 'android/app/src/main/AndroidManifest.xml'
s = open(m, encoding='utf-8').read()
perms = ('<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>\n'
         '<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>\n'
         '<uses-permission android:name="android.permission.VIBRATE"/>\n')
recv = ('<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>\n'
        '<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">'
        '<intent-filter><action android:name="android.intent.action.BOOT_COMPLETED"/>'
        '<action android:name="android.intent.action.MY_PACKAGE_REPLACED"/></intent-filter></receiver>\n')
view = '<intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>'
if 'POST_NOTIFICATIONS' not in s:
    s = s.replace('<application', perms + '<application', 1)
    s = s.replace('</application>', recv + '</application>', 1)
    if '</queries>' in s:
        s = s.replace('</queries>', view + '</queries>', 1)
    else:
        s = s.replace('</manifest>', '<queries>' + view + '</queries>\n</manifest>', 1)
    s = s.replace('android:label="creatorflow"', 'android:label="CreatorFlow"')
open(m, 'w', encoding='utf-8').write(s)

# ---- Gradle: core library desugaring ----
kts = 'android/app/build.gradle.kts'
grv = 'android/app/build.gradle'
if os.path.exists(kts):
    g = open(kts, encoding='utf-8').read()
    g = g.replace('compileOptions {', 'compileOptions {\n        isCoreLibraryDesugaringEnabled = true', 1)
    g += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")\n}\n'
    open(kts, 'w', encoding='utf-8').write(g)
elif os.path.exists(grv):
    g = open(grv, encoding='utf-8').read()
    g = g.replace('compileOptions {', 'compileOptions {\n        coreLibraryDesugaringEnabled true', 1)
    g += "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'\n}\n"
    open(grv, 'w', encoding='utf-8').write(g)
else:
    raise SystemExit('No app gradle file found')
print('Android patched')
