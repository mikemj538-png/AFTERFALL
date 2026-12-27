#include "AfterfallGreyboxWorld.h"

#include "Components/DirectionalLightComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Components/SkyLightComponent.h"
#include "Engine/World.h"
#include "Player/AfterfallTestInfected.h"
#include "UObject/ConstructorHelpers.h"

AAfterfallGreyboxWorld::AAfterfallGreyboxWorld()
{
    PrimaryActorTick.bCanEverTick = false;

    CityGeometry = CreateDefaultSubobject<UInstancedStaticMeshComponent>(TEXT("CityGeometry"));
    SetRootComponent(CityGeometry);
    CityGeometry->SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
    CityGeometry->SetCollisionObjectType(ECC_WorldStatic);
    CityGeometry->SetMobility(EComponentMobility::Static);

    ConstructorHelpers::FObjectFinder<UStaticMesh> CubeMesh(TEXT("/Engine/BasicShapes/Cube.Cube"));
    if (CubeMesh.Succeeded())
    {
        CityGeometry->SetStaticMesh(CubeMesh.Object);
        BuildTestDistrict();
    }

    SunLight = CreateDefaultSubobject<UDirectionalLightComponent>(TEXT("DistrictSun"));
    SunLight->SetupAttachment(RootComponent);
    SunLight->SetRelativeRotation(FRotator(-48.0f, -32.0f, 0.0f));
    SunLight->SetIntensity(8.0f);
    SunLight->SetMobility(EComponentMobility::Movable);

    SkyLight = CreateDefaultSubobject<USkyLightComponent>(TEXT("DistrictSky"));
    SkyLight->SetupAttachment(RootComponent);
    SkyLight->SetIntensity(1.0f);
    SkyLight->SetMobility(EComponentMobility::Movable);
}

void AAfterfallGreyboxWorld::AddBlock(const FVector& Location, const FVector& Scale)
{
    if (CityGeometry)
    {
        CityGeometry->AddInstance(FTransform(FRotator::ZeroRotator, Location, Scale));
    }
}

void AAfterfallGreyboxWorld::BuildTestDistrict()
{
    // Broad foundation. Its top surface is at Z=-100, leaving the default pawn spawn clear.
    AddBlock(FVector(0.0f, 0.0f, -150.0f), FVector(100.0f, 100.0f, 1.0f));

    // Main road and cross street.
    AddBlock(FVector(0.0f, 0.0f, -92.0f), FVector(100.0f, 9.0f, 0.08f));
    AddBlock(FVector(0.0f, 0.0f, -91.0f), FVector(9.0f, 100.0f, 0.08f));

    // Ruined-city building shells, kept outside the initial spawn lane.
    AddBlock(FVector(1050.0f, 720.0f, 360.0f), FVector(7.0f, 6.0f, 9.2f));
    AddBlock(FVector(1050.0f, -760.0f, 280.0f), FVector(6.0f, 8.0f, 7.6f));
    AddBlock(FVector(-1120.0f, 760.0f, 430.0f), FVector(8.0f, 7.0f, 10.6f));
    AddBlock(FVector(-1150.0f, -720.0f, 320.0f), FVector(7.0f, 6.0f, 8.4f));
    AddBlock(FVector(2100.0f, 300.0f, 250.0f), FVector(5.0f, 9.0f, 7.0f));
    AddBlock(FVector(-2200.0f, -250.0f, 300.0f), FVector(6.0f, 8.0f, 8.0f));

    // Broken wall segments and street-level cover.
    AddBlock(FVector(420.0f, 260.0f, -48.0f), FVector(3.2f, 0.35f, 1.0f));
    AddBlock(FVector(620.0f, -300.0f, -48.0f), FVector(2.2f, 0.35f, 1.0f));
    AddBlock(FVector(-430.0f, 320.0f, -48.0f), FVector(2.8f, 0.35f, 1.0f));
    AddBlock(FVector(-620.0f, -280.0f, -48.0f), FVector(2.4f, 0.35f, 1.0f));

    // Scattered rubble and concrete barriers.
    AddBlock(FVector(300.0f, 520.0f, -68.0f), FVector(1.2f, 0.9f, 0.55f));
    AddBlock(FVector(-260.0f, -510.0f, -68.0f), FVector(1.0f, 1.1f, 0.55f));
    AddBlock(FVector(760.0f, 180.0f, -68.0f), FVector(1.4f, 0.65f, 0.55f));
    AddBlock(FVector(-820.0f, 130.0f, -68.0f), FVector(1.3f, 0.8f, 0.55f));
    AddBlock(FVector(80.0f, -680.0f, -68.0f), FVector(1.1f, 1.0f, 0.55f));
    AddBlock(FVector(-80.0f, 690.0f, -68.0f), FVector(1.2f, 0.8f, 0.55f));
}

void AAfterfallGreyboxWorld::BeginPlay()
{
    Super::BeginPlay();

    if (GetWorld() && GetWorld()->GetNetMode() != NM_Client)
    {
        FActorSpawnParameters SpawnParameters;
        SpawnParameters.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AdjustIfPossibleButAlwaysSpawn;
        GetWorld()->SpawnActor<AAfterfallTestInfected>(
            AAfterfallTestInfected::StaticClass(),
            FVector(850.0f, 0.0f, 0.0f),
            FRotator::ZeroRotator,
            SpawnParameters
        );
    }
}
