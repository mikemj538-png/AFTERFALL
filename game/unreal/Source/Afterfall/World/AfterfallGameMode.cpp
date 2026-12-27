#include "AfterfallGameMode.h"
#include "Player/AfterfallCharacter.h"
#include "World/AfterfallGreyboxWorld.h"
#include "Engine/World.h"

AAfterfallGameMode::AAfterfallGameMode()
{
    DefaultPawnClass = AAfterfallCharacter::StaticClass();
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
