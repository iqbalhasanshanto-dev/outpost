# Keep Room database implementations (including WorkManager's WorkDatabase_Impl)
# so R8 full mode in AGP 9+ does not obfuscate/strip reflection-instantiated classes.
-keep class * extends androidx.room.RoomDatabase
-keep @androidx.room.Entity class *
-dontwarn androidx.room.paging.**

# Keep WorkManager and AndroidX Startup initializers/workers used by Flutter's workmanager plugin.
-keep class androidx.work.** { *; }
-keep class * extends androidx.work.ListenableWorker {
    public <init>(android.content.Context, androidx.work.WorkerParameters);
}
-keep class * extends androidx.startup.Initializer {
    <init>();
}
