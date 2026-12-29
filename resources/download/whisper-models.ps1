# Speech-to-text models for whisper.cpp, selected with $WHISPER_MODELS in
# dfirws-config.ps1. Names that start with "kb-" are trained for Swedish by the
# National Library of Sweden. The others handle many languages. The versions are
# fixed, so the checksums also protect against a changed file.
$WHISPER_DEFAULT_MODELS = @('kb-large-q5', 'large-v3-turbo-q5')
$WHISPER_MODEL_CATALOG = [ordered]@{
    'kb-large-q5' = @{
        Uri = 'https://huggingface.co/KBLab/kb-whisper-large/resolve/d5d5984b4d8f7c4847a8ea203f1976285fb28300/ggml-model-q5_0.bin'
        Sha256 = '6d2863812d7410322bb7d8647a5c7260761300fa946714c9ed66d22bb30bcb19'
    }
    'kb-large' = @{
        Uri = 'https://huggingface.co/KBLab/kb-whisper-large/resolve/d5d5984b4d8f7c4847a8ea203f1976285fb28300/ggml-model.bin'
        Sha256 = 'b66f2dda369a88f6c03fe37326d7cc37aa216f6f34e6fc1be686e497ba9c2f39'
    }
    'kb-medium-q5' = @{
        Uri = 'https://huggingface.co/KBLab/kb-whisper-medium/resolve/0abe10b9d7f75d0902656e5c06c5c4d549604dc5/ggml-model-q5_0.bin'
        Sha256 = '7f8762e0ade9e0073674c0d5acae942a0b1ea98add9baa008ee89c94eaba43d0'
    }
    'kb-medium' = @{
        Uri = 'https://huggingface.co/KBLab/kb-whisper-medium/resolve/0abe10b9d7f75d0902656e5c06c5c4d549604dc5/ggml-model.bin'
        Sha256 = '1b7842bc1c3f79fb3bf043a0a3590961d625a49ef3ccbdceb00e738c5dd8b015'
    }
    'kb-small-q5' = @{
        Uri = 'https://huggingface.co/KBLab/kb-whisper-small/resolve/3564d61a42fc210ceaa55a22a96dd64478959c78/ggml-model-q5_0.bin'
        Sha256 = '6768836a51abc902e420c613153e6d418c90ea2774e913274d02ab23170225b7'
    }
    'kb-small' = @{
        Uri = 'https://huggingface.co/KBLab/kb-whisper-small/resolve/3564d61a42fc210ceaa55a22a96dd64478959c78/ggml-model.bin'
        Sha256 = 'de6911330cbdc131362f7a955682b65c8a5a2394caba73e7ea821a9822efb8c6'
    }
    'large-v3-turbo-q5' = @{
        Uri = 'https://huggingface.co/ggerganov/whisper.cpp/resolve/5359861c739e955e79d9a303bcbc70fb988958b1/ggml-large-v3-turbo-q5_0.bin'
        Sha256 = '394221709cd5ad1f40c46e6031ca61bce88931e6e088c188294c6d5a55ffa7e2'
    }
    'large-v3-turbo-q8' = @{
        Uri = 'https://huggingface.co/ggerganov/whisper.cpp/resolve/5359861c739e955e79d9a303bcbc70fb988958b1/ggml-large-v3-turbo-q8_0.bin'
        Sha256 = '317eb69c11673c9de1e1f0d459b253999804ec71ac4c23c17ecf5fbe24e259a1'
    }
    'large-v3-turbo' = @{
        Uri = 'https://huggingface.co/ggerganov/whisper.cpp/resolve/5359861c739e955e79d9a303bcbc70fb988958b1/ggml-large-v3-turbo.bin'
        Sha256 = '1fc70f774d38eb169993ac391eea357ef47c88757ef72ee5943879b7e8e2bc69'
    }
    'large-v3-q5' = @{
        Uri = 'https://huggingface.co/ggerganov/whisper.cpp/resolve/5359861c739e955e79d9a303bcbc70fb988958b1/ggml-large-v3-q5_0.bin'
        Sha256 = 'd75795ecff3f83b5faa89d1900604ad8c780abd5739fae406de19f23ecd98ad1'
    }
    'large-v3' = @{
        Uri = 'https://huggingface.co/ggerganov/whisper.cpp/resolve/5359861c739e955e79d9a303bcbc70fb988958b1/ggml-large-v3.bin'
        Sha256 = '64d182b440b98d5203c4f9bd541544d84c605196c4f7b845dfa11fb23594d1e2'
    }
    'medium-q5' = @{
        Uri = 'https://huggingface.co/ggerganov/whisper.cpp/resolve/5359861c739e955e79d9a303bcbc70fb988958b1/ggml-medium-q5_0.bin'
        Sha256 = '19fea4b380c3a618ec4723c3eef2eb785ffba0d0538cf43f8f235e7b3b34220f'
    }
    'small-q5' = @{
        Uri = 'https://huggingface.co/ggerganov/whisper.cpp/resolve/5359861c739e955e79d9a303bcbc70fb988958b1/ggml-small-q5_1.bin'
        Sha256 = 'ae85e4a935d7a567bd102fe55afc16bb595bdb618e11b2fc7591bc08120411bb'
    }
}
# Finds the parts with speech. Small, and downloaded together with any model.
$WHISPER_VAD_MODEL = @{
    Uri = 'https://huggingface.co/ggml-org/whisper-vad/resolve/9ffd54a1e1ee413ddf265af9913beaf518d1639b/ggml-silero-v6.2.0.bin'
    Sha256 = '2aa269b785eeb53a82983a20501ddf7c1d9c48e33ab63a41391ac6c9f7fb6987'
}

# Downloads the selected models and removes known models that are no longer
# selected. Other files in the directory are kept. Returns the available models.
function Update-WhisperModel {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '')]
    param(
        [AllowEmptyCollection()][AllowNull()][string[]]$Selected,
        [string]$Directory = '.\mount\Tools\whisper-models'
    )
    $wanted = @(foreach ($name in $Selected) {
        if (!$name) { continue }
        if ($WHISPER_MODEL_CATALOG.Contains($name)) { $name.ToLower() } else {
            Write-SynchronizedLog "Error: Unknown model '$name' in WHISPER_MODELS. Available: $($WHISPER_MODEL_CATALOG.Keys -join ', ')."
        }
    }) | Select-Object -Unique
    # A misspelled name must not remove the models that are already there.
    $valid = @($wanted).Count -or !@($Selected | Where-Object { $_ }).Count
    if ($valid) {
        foreach ($name in $WHISPER_MODEL_CATALOG.Keys) {
            $file = Join-Path $Directory "whisper-$name.bin"
            if ($name -notin $wanted -and (Test-Path -LiteralPath $file)) {
                Write-SynchronizedLog "Removing $file, because it is not in WHISPER_MODELS."
                Remove-Item -LiteralPath $file -Force
            }
        }
    }
    if (!$wanted) { return }
    Get-FileFromUri -Uri $WHISPER_VAD_MODEL.Uri -FilePath "$Directory\whisper-vad.bin" -CheckURL 'Yes' -Sha256 $WHISPER_VAD_MODEL.Sha256 | Out-Null
    foreach ($name in $wanted) {
        $file = "$Directory\whisper-$name.bin"
        $model = $WHISPER_MODEL_CATALOG[$name]
        Get-FileFromUri -Uri $model.Uri -FilePath $file -CheckURL 'Yes' -Sha256 $model.Sha256 | Out-Null
        if (Test-Path -LiteralPath $file) { $name }
    }
}
