#include "AfterfallHUD.h"

#include "Engine/Canvas.h"
#include "Engine/Engine.h"
#include "Player/AfterfallCharacter.h"

void AAfterfallHUD::DrawHUD()
{
    Super::DrawHUD();

    if (!Canvas || !GEngine)
    {
        return;
    }

    const AAfterfallCharacter* Survivor = Cast<AAfterfallCharacter>(GetOwningPawn());
    const float Health = Survivor ? Survivor->GetCurrentHealth() : 0.0f;
    const float MaxHealthValue = Survivor ? Survivor->GetMaxHealth() : 100.0f;

    Canvas->DrawText(
        GEngine->GetSmallFont(),
        FString::Printf(TEXT("AFTERFALL  |  SURVIVOR HEALTH: %.0f / %.0f"), Health, MaxHealthValue),
        40.0f,
        34.0f,
        1.35f,
        1.35f
    );

    Canvas->DrawText(
        GEngine->GetSmallFont(),
        TEXT("OBJECTIVE: Survive the infected encounter"),
        40.0f,
        66.0f,
        1.0f,
        1.0f
    );

    Canvas->DrawText(
        GEngine->GetSmallFont(),
        TEXT("+"),
        Canvas->ClipX * 0.5f - 4.0f,
        Canvas->ClipY * 0.5f - 8.0f,
        1.0f,
        1.0f
    );
}
