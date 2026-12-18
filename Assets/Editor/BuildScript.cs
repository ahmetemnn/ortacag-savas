using System;
using System.IO;
using System.Linq;
using UnityEditor;
using UnityEditor.Build.Reporting;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;

/// <summary>
/// Editör açmadan (GitHub Actions içinde) derleme yapmak için.
/// Gerekli sahne ve malzemeleri üretir, Android ayarlarını yapar ve APK çıkarır.
/// Kullanım: -executeMethod BuildScript.BuildAndroid [-customBuildPath yol/oyun.apk]
/// </summary>
public static class BuildScript
{
    const string ScenePath = "Assets/Scenes/Main.unity";
    const string MatDir = "Assets/Resources/Mats";

    [MenuItem("Ortacag/Hazırlık (sahne + malzeme)")]
    public static void Prepare()
    {
        EnsureMaterials();
        EnsureScene();
        AssetDatabase.SaveAssets();
        AssetDatabase.Refresh();
    }

    static void EnsureMaterials()
    {
        Directory.CreateDirectory(MatDir);
        string path = MatDir + "/Base.mat";
        Material m = AssetDatabase.LoadAssetAtPath<Material>(path);
        if (m == null)
        {
            m = new Material(Shader.Find("Standard")) { name = "Base", enableInstancing = true };
            AssetDatabase.CreateAsset(m, path);
        }
    }

    static void EnsureScene()
    {
        Directory.CreateDirectory(Path.GetDirectoryName(ScenePath));
        if (!File.Exists(ScenePath))
        {
            // Boş sahne: her şeyi GameBootstrap çalışma anında kurar.
            Scene s = EditorSceneManager.NewScene(NewSceneSetup.DefaultGameObjects, NewSceneMode.Single);
            EditorSceneManager.SaveScene(s, ScenePath);
        }
        EditorBuildSettings.scenes = new[] { new EditorBuildSettingsScene(ScenePath, true) };
    }

    static void ConfigureAndroid()
    {
        PlayerSettings.companyName = "OrtacagSavas";
        PlayerSettings.productName = "Ortaçağ Savaş";
        PlayerSettings.SetApplicationIdentifier(UnityEditor.Build.NamedBuildTarget.Android, "com.ortacagsavas.oyun");
        PlayerSettings.SetScriptingBackend(UnityEditor.Build.NamedBuildTarget.Android, ScriptingImplementation.IL2CPP);
        PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64;
        PlayerSettings.Android.minSdkVersion = AndroidSdkVersions.AndroidApiLevel24;
        PlayerSettings.defaultInterfaceOrientation = UIOrientation.LandscapeLeft;
        PlayerSettings.allowedAutorotateToLandscapeLeft = true;
        PlayerSettings.allowedAutorotateToLandscapeRight = true;
        PlayerSettings.allowedAutorotateToPortrait = false;
        PlayerSettings.allowedAutorotateToPortraitUpsideDown = false;
        PlayerSettings.colorSpace = ColorSpace.Linear;
        PlayerSettings.gpuSkinning = true;

        // Sürüm numarası: GitHub çalıştırma numarası varsa onu kullan
        string run = Environment.GetEnvironmentVariable("GITHUB_RUN_NUMBER");
        if (int.TryParse(run, out int n))
        {
            PlayerSettings.Android.bundleVersionCode = n;
            PlayerSettings.bundleVersion = "0.1." + n;
        }
        EditorUserBuildSettings.buildAppBundle = false; // telefona doğrudan kurulabilen APK
    }

    public static void BuildAndroid()
    {
        try
        {
            Prepare();
            ConfigureAndroid();

            string output = GetArg("-customBuildPath") ?? "build/Android/OrtacagSavas.apk";
            if (!output.EndsWith(".apk")) output = Path.Combine(output, "OrtacagSavas.apk");
            Directory.CreateDirectory(Path.GetDirectoryName(Path.GetFullPath(output)));

            BuildPlayerOptions opts = new BuildPlayerOptions
            {
                scenes = EditorBuildSettings.scenes.Where(s => s.enabled).Select(s => s.path).ToArray(),
                locationPathName = output,
                target = BuildTarget.Android,
                options = BuildOptions.None
            };
            BuildReport report = BuildPipeline.BuildPlayer(opts);
            Debug.Log("[BuildScript] Sonuç: " + report.summary.result + ", boyut: " + report.summary.totalSize + " bayt, çıktı: " + output);
            if (Application.isBatchMode)
                EditorApplication.Exit(report.summary.result == BuildResult.Succeeded ? 0 : 1);
        }
        catch (Exception e)
        {
            Debug.LogException(e);
            if (Application.isBatchMode) EditorApplication.Exit(1);
        }
    }

    static string GetArg(string name)
    {
        string[] args = Environment.GetCommandLineArgs();
        for (int i = 0; i < args.Length - 1; i++)
            if (args[i] == name) return args[i + 1];
        return null;
    }
}
