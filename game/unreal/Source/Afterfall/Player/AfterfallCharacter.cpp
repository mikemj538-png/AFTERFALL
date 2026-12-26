#include "AfterfallCharacter.h"

#include "Camera/CameraComponent.h"
#include "Components/InputComponent.h"
#include "Components/CapsuleComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/SpringArmComponent.h"
#include "InputCoreTypes.h"

AAfterfallCharacter::AAfterfallCharacter()
{
    PrimaryActorTick.bCanEverTick = false;

    GetCapsuleComponent()->InitCapsuleSize(42.0f, 96.0f);

    bUseControllerRotationPitch = false;
    bUseControllerRotationYaw = false;
    bUseControllerRotationRoll = false;

    if (UCharacterMovementComponent* Movement = GetCharacterMovement())
    {
        Movement->bOrientRotationToMovement = true;
        Movement->RotationRate = FRotator(0.0f, 540.0f, 0.0f);
        Movement->JumpZVelocity = 500.0f;
        Movement->AirControl = 0.25f;
        Movement->MaxWalkSpeed = 600.0f;
    }

    CameraBoom = CreateDefaultSubobject<USpringArmComponent>(TEXT("CameraBoom"));
    CameraBoom->SetupAttachment(RootComponent);
    CameraBoom->TargetArmLength = ThirdPersonCameraDistance;
    CameraBoom->bUsePawnControlRotation = true;
    CameraBoom->bEnableCameraLag = true;
    CameraBoom->CameraLagSpeed = 12.0f;

    FollowCamera = CreateDefaultSubobject<UCameraComponent>(TEXT("FollowCamera"));
    FollowCamera->SetupAttachment(CameraBoom, USpringArmComponent::SocketName);
    FollowCamera->bUsePawnControlRotation = false;

    ApplyCameraPerspective();
}

void AAfterfallCharacter::SetupPlayerInputComponent(UInputComponent* PlayerInputComponent)
{
    Super::SetupPlayerInputComponent(PlayerInputComponent);

    check(PlayerInputComponent);
    PlayerInputComponent->BindKey(EKeys::V, IE_Pressed, this, &AAfterfallCharacter::ToggleCameraPerspective);
}

void AAfterfallCharacter::ToggleCameraPerspective()
{
    bIsFirstPerson = !bIsFirstPerson;
    ApplyCameraPerspective();
}

void AAfterfallCharacter::ApplyCameraPerspective()
{
    if (!CameraBoom || !GetMesh())
    {
        return;
    }

    CameraBoom->TargetArmLength = bIsFirstPerson ? 0.0f : ThirdPersonCameraDistance;
    CameraBoom->SocketOffset = bIsFirstPerson
        ? FVector(0.0f, 0.0f, FirstPersonCameraHeight)
        : FVector(0.0f, 55.0f, 65.0f);

    GetMesh()->SetOwnerNoSee(bIsFirstPerson);
    GetMesh()->SetOnlyOwnerSee(false);
}
