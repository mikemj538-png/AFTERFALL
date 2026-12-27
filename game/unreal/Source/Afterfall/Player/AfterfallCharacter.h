#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "AfterfallCharacter.generated.h"

class UCameraComponent;
class USpringArmComponent;
class UStaticMeshComponent;

UCLASS()
class AFTERFALL_API AAfterfallCharacter : public ACharacter
{
    GENERATED_BODY()

public:
    AAfterfallCharacter();

    virtual void SetupPlayerInputComponent(UInputComponent* PlayerInputComponent) override;
    virtual float TakeDamage(float DamageAmount, FDamageEvent const& DamageEvent, AController* EventInstigator, AActor* DamageCauser) override;

    UFUNCTION(BlueprintPure, Category = "AFTERFALL|Survival")
    float GetCurrentHealth() const { return CurrentHealth; }

    UFUNCTION(BlueprintPure, Category = "AFTERFALL|Survival")
    float GetMaxHealth() const { return MaxHealth; }

    UFUNCTION(BlueprintCallable, Category = "AFTERFALL|Camera")
    void ToggleCameraPerspective();

protected:
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "AFTERFALL|Camera")
    TObjectPtr<USpringArmComponent> CameraBoom;

    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "AFTERFALL|Camera")
    TObjectPtr<UCameraComponent> FollowCamera;

    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "AFTERFALL|Character")
    TArray<TObjectPtr<UStaticMeshComponent>> PlaceholderBodyParts;

    UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "AFTERFALL|Camera", meta = (ClampMin = "0.0"))
    float ThirdPersonCameraDistance = 320.0f;

    UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "AFTERFALL|Camera", meta = (ClampMin = "0.0"))
    float FirstPersonCameraHeight = 64.0f;

    UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "AFTERFALL|Movement", meta = (ClampMin = "1.0"))
    float WalkSpeed = 420.0f;

    UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "AFTERFALL|Movement", meta = (ClampMin = "1.0"))
    float SprintSpeed = 650.0f;

    UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "AFTERFALL|Survival", meta = (ClampMin = "1.0"))
    float MaxHealth = 100.0f;

    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "AFTERFALL|Survival")
    float CurrentHealth = 100.0f;

private:
    bool bIsFirstPerson = false;
    void ApplyCameraPerspective();
    void MoveForward(float Value);
    void MoveRight(float Value);
    void Turn(float Value);
    void LookUp(float Value);
    void HandleJumpPressed();
    void HandleJumpReleased();
    void StartSprinting();
    void StopSprinting();
};
