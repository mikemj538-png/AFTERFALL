#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "AfterfallGameMode.generated.h"

class APlayerStart;

UCLASS()
class AFTERFALL_API AAfterfallGameMode : public AGameModeBase
{
    GENERATED_BODY()

public:
    AAfterfallGameMode();
    virtual void BeginPlay() override;
    virtual AActor* ChoosePlayerStart_Implementation(AController* Player) override;

private:
    UPROPERTY()
    TObjectPtr<APlayerStart> RuntimePlayerStart;
};
