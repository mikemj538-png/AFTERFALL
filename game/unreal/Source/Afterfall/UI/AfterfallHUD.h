#pragma once

#include "CoreMinimal.h"
#include "GameFramework/HUD.h"
#include "AfterfallHUD.generated.h"

UCLASS()
class AFTERFALL_API AAfterfallHUD : public AHUD
{
    GENERATED_BODY()

public:
    virtual void DrawHUD() override;
};
