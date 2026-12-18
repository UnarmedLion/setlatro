param(
    [Parameter(Mandatory=$true)][string]$PfxPath,
    [Parameter(Mandatory=$true)][string]$CertOutPath,
    [string]$DataToSignPath,
    [string]$SigOutPath
)

$ErrorActionPreference = "Stop"
$password = "setlatroandroid21"

if (-not (Test-Path $PfxPath)) {
    $rsa = [System.Security.Cryptography.RSA]::Create(2048)
    $req = New-Object System.Security.Cryptography.X509Certificates.CertificateRequest(
        "CN=SetlatroAndroid, O=Setlatro",
        $rsa,
        [System.Security.Cryptography.HashAlgorithmName]::SHA256,
        [System.Security.Cryptography.RSASignaturePadding]::Pkcs1
    )
    $cert = $req.CreateSelfSigned([DateTimeOffset]::UtcNow.AddDays(-1), [DateTimeOffset]::UtcNow.AddYears(25))
    $pfxBytes = $cert.Export([System.Security.Cryptography.X509Certificates.X509ContentType]::Pfx, $password)
    [System.IO.File]::WriteAllBytes($PfxPath, $pfxBytes)
    $cert.Dispose()
    $rsa.Dispose()
    Write-Output "Created new signing key: $PfxPath"
}

$cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2(
    $PfxPath,
    $password,
    [System.Security.Cryptography.X509Certificates.X509KeyStorageFlags]::Exportable
)
[System.IO.File]::WriteAllBytes($CertOutPath, $cert.RawData)

if ($DataToSignPath -and $SigOutPath) {
    $data = [System.IO.File]::ReadAllBytes($DataToSignPath)
    $rsa = [System.Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPrivateKey($cert)
    $sig = $rsa.SignData(
        $data,
        [System.Security.Cryptography.HashAlgorithmName]::SHA256,
        [System.Security.Cryptography.RSASignaturePadding]::Pkcs1
    )
    [System.IO.File]::WriteAllBytes($SigOutPath, $sig)
    $rsa.Dispose()
}
$cert.Dispose()
