param([string] $MappingPath = 'build/app/outputs/mapping/release/mapping.txt')

$ErrorActionPreference = 'Stop'
$mapping = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $MappingPath).Path)
$jniTypes = @(
    'io.flutter.plugins.sharedpreferences.SharedPreferencesApiRegistrar',
    'kotlin.coroutines.Continuation',
    'kotlin.coroutines.intrinsics.IntrinsicsKt',
    'kotlin.coroutines.intrinsics.CoroutineSingletons',
    'kotlin.Result',
    'kotlin.Result$Failure',
    'kotlin.Unit'
)
foreach ($type in $jniTypes) {
    $literal = [regex]::Escape($type)
    if ($mapping -notmatch ('(?m)^' + $literal + ' -> ' + $literal + ':\r?$')) {
        throw "JNI ABI check failed: R8 renamed or removed '$type'."
    }
}
Write-Output "JNI ABI names preserved for $($jniTypes.Count) shared_preferences/Kotlin types."
