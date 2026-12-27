#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "AfterfallTestInfected.generated.h"

class UStaticMeshComponent;

UCLASS()
class AFTERFALL_API AAfterfallTestInfected : public ACharacter
{
    GENERATED_BODY()

public:
    AAfterfallTestInfected();
    virtual void Tick(float DeltaSeconds) override;

protected:
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "AFTERFALL|Infected")
    TObjectPtr<UStaticMeshComponent> Torso;

    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "AFTERFALL|Infected")
    TObjectPtr<UStaticMeshComponent> Head;

    UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "AFTERFALL|Infected", meta = (ClampMin = "1.0"))
    float ChaseSpeed = 230.0f;

    UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "AFTERFALL|Infected", meta = (ClampMin = "0.0"))
    float AttackDamage = 8.0f;

    UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "AFTERFALL|Infected", meta = (ClampMin = "0.1"))
    float AttackCooldown = 1.25f;

private:
    float LastAttackTime = -1000.0f;
};
