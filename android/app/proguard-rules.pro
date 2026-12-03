# shared_preferences_android 2.5.x calls suspend methods through JNI using the
# literal kotlin/coroutines/Continuation descriptor. @Keep on its registrar
# preserves method names, but R8 can still rename this parameter type and make
# every preference read fail with NoSuchMethodError in release builds.
-keep interface kotlin.coroutines.Continuation { *; }
# jni 1.1 also resolves these Kotlin coroutine/result classes by literal name
# (jni/lib/src/kotlin.dart), including the suspended marker and failure fields.
-keep class kotlin.coroutines.** { *; }
-keep interface kotlin.coroutines.** { *; }
-keep class kotlin.Result { *; }
-keep class kotlin.Result$Failure { *; }
-keep class kotlin.Unit { *; }
