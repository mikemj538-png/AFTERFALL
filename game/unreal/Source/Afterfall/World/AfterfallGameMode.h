#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "AfterfallGameMode.generated.h"

UCLASS()
class AFTERFALL_API AAfterfallGameMode : public AGameModeBase
{
    GENERATED_BODY()

public:
    AAfterfallGameMode();
    virtual void BeginPlay() override;
};
