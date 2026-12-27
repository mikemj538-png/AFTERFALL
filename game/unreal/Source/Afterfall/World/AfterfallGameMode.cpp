#include "AfterfallGameMode.h"

#include "GameFramework/PlayerStart.h"
#include "Player/AfterfallCharacter.h"
#include "UI/AfterfallHUD.h"
#include "World/AfterfallGreyboxWorld.h"
#include "Engine/World.h"

AAfterfallGameMode::AAfterfallGameMode()
{
    DefaultPawnClass = AAfterfallCharacter::StaticClass();
    HUDClass = AAfterfallHUD::StaticClass();
}

AActor* AAfterfallGameMode::ChoosePlayerStart_Implementation(AController* Player)
{
    if (!RuntimePlayerStart && GetWorld())
    {
        FActorSpawnParameters SpawnParameters;
        SpawnParameters.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
        RuntimePlayerStart = GetWorld()->SpawnActor<APlayerStart>(
            APlayerStart::StaticClass(),
            FTransform(FRotator::ZeroRotator, FVector(0.0f, 0.0f, 0.0f)),
            SpawnParameters
        );
    }

    return RuntimePlayerStart.Get();
}

void AAfterfallGameMode::BeginPlay()
{
    Super::BeginPlay();

    if (GetWorld() && GetWorld()->GetNetMode() != NM_Client)
    {
        FActorSpawnParameters SpawnParameters;
        SpawnParameters.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AdjustIfPossibleButAlwaysSpawn;
        GetWorld()->SpawnActor<AAfterfallGreyboxWorld>(
            AAfterfallGreyboxWorld::StaticClass(),
            FVector::ZeroVector,
            FRotator::ZeroRotator,
            SpawnParameters
        );
    }
}
