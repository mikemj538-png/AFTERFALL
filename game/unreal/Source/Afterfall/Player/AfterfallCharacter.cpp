#include "AfterfallCharacter.h"

#include "Camera/CameraComponent.h"
#include "Components/CapsuleComponent.h"
#include "Components/InputComponent.h"
#include "Components/StaticMeshComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/SpringArmComponent.h"
#include "InputCoreTypes.h"
#include "Math/RotationMatrix.h"
#include "UObject/ConstructorHelpers.h"

AAfterfallCharacter::AAfterfallCharacter()
{
    PrimaryActorTick.bCanEverTick = false;
    CurrentHealth = MaxHealth;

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
        Movement->MaxWalkSpeed = WalkSpeed;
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

    // Temporary visible survivor proxy built from engine primitives.
    // This avoids a hard dependency on an imported character asset during the first playable test.
    ConstructorHelpers::FObjectFinder<UStaticMesh> CubeMesh(TEXT("/Engine/BasicShapes/Cube.Cube"));
    ConstructorHelpers::FObjectFinder<UStaticMesh> SphereMesh(TEXT("/Engine/BasicShapes/Sphere.Sphere"));

    if (CubeMesh.Succeeded() && SphereMesh.Succeeded())
    {
        const auto AddBodyPart = [this](const FName ComponentName, UStaticMesh* Mesh,
            const FVector& Location, const FVector& Scale, const FRotator& Rotation = FRotator::ZeroRotator)
        {
            UStaticMeshComponent* Part = CreateDefaultSubobject<UStaticMeshComponent>(ComponentName);
            Part->SetupAttachment(RootComponent);
            Part->SetStaticMesh(Mesh);
            Part->SetCollisionEnabled(ECollisionEnabled::NoCollision);
            Part->SetGenerateOverlapEvents(false);
            Part->SetRelativeLocation(Location);
            Part->SetRelativeRotation(Rotation);
            Part->SetRelativeScale3D(Scale);
            Part->SetCastShadow(true);
            PlaceholderBodyParts.Add(Part);
        };

        AddBodyPart(TEXT("ProxyTorso"), CubeMesh.Object, FVector(0.0f, 0.0f, 12.0f), FVector(0.34f, 0.24f, 0.46f));
        AddBodyPart(TEXT("ProxyPelvis"), CubeMesh.Object, FVector(0.0f, 0.0f, -22.0f), FVector(0.28f, 0.23f, 0.20f));
        AddBodyPart(TEXT("ProxyHead"), SphereMesh.Object, FVector(0.0f, 0.0f, 55.0f), FVector(0.15f, 0.15f, 0.17f));
        AddBodyPart(TEXT("ProxyLeftArm"), CubeMesh.Object, FVector(0.0f, -25.0f, 12.0f), FVector(0.11f, 0.11f, 0.37f), FRotator(0.0f, 0.0f, -8.0f));
        AddBodyPart(TEXT("ProxyRightArm"), CubeMesh.Object, FVector(0.0f, 25.0f, 12.0f), FVector(0.11f, 0.11f, 0.37f), FRotator(0.0f, 0.0f, 8.0f));
        AddBodyPart(TEXT("ProxyLeftLeg"), CubeMesh.Object, FVector(0.0f, -11.0f, -57.0f), FVector(0.13f, 0.14f, 0.40f));
        AddBodyPart(TEXT("ProxyRightLeg"), CubeMesh.Object, FVector(0.0f, 11.0f, -57.0f), FVector(0.13f, 0.14f, 0.40f));
        AddBodyPart(TEXT("ProxyBackpack"), CubeMesh.Object, FVector(-13.0f, 0.0f, 15.0f), FVector(0.20f, 0.25f, 0.30f));
    }

    ApplyCameraPerspective();
}

float AAfterfallCharacter::TakeDamage(const float DamageAmount, FDamageEvent const& DamageEvent, AController* EventInstigator, AActor* DamageCauser)
{
    const float AppliedDamage = Super::TakeDamage(DamageAmount, DamageEvent, EventInstigator, DamageCauser);
    if (AppliedDamage > 0.0f && CurrentHealth > 0.0f)
    {
        CurrentHealth = FMath::Clamp(CurrentHealth - AppliedDamage, 0.0f, MaxHealth);
        UE_LOG(LogTemp, Warning, TEXT("AFTERFALL survivor health: %.0f / %.0f"), CurrentHealth, MaxHealth);
        if (CurrentHealth <= 0.0f)
        {
            GetCharacterMovement()->DisableMovement();
            UE_LOG(LogTemp, Warning, TEXT("AFTERFALL survivor down. Respawn flow is not implemented yet."));
        }
    }
    return AppliedDamage;
}

void AAfterfallCharacter::SetupPlayerInputComponent(UInputComponent* PlayerInputComponent)
{
    Super::SetupPlayerInputComponent(PlayerInputComponent);

    check(PlayerInputComponent);

    PlayerInputComponent->BindAxis(TEXT("MoveForward"), this, &AAfterfallCharacter::MoveForward);
    PlayerInputComponent->BindAxis(TEXT("MoveRight"), this, &AAfterfallCharacter::MoveRight);
    PlayerInputComponent->BindAxis(TEXT("Turn"), this, &AAfterfallCharacter::Turn);
    PlayerInputComponent->BindAxis(TEXT("LookUp"), this, &AAfterfallCharacter::LookUp);

    PlayerInputComponent->BindAction(TEXT("Jump"), IE_Pressed, this, &AAfterfallCharacter::HandleJumpPressed);
    PlayerInputComponent->BindAction(TEXT("Jump"), IE_Released, this, &AAfterfallCharacter::HandleJumpReleased);
    PlayerInputComponent->BindAction(TEXT("Sprint"), IE_Pressed, this, &AAfterfallCharacter::StartSprinting);
    PlayerInputComponent->BindAction(TEXT("Sprint"), IE_Released, this, &AAfterfallCharacter::StopSprinting);
    PlayerInputComponent->BindAction(TEXT("ToggleCamera"), IE_Pressed, this, &AAfterfallCharacter::ToggleCameraPerspective);
}

void AAfterfallCharacter::ToggleCameraPerspective()
{
    bIsFirstPerson = !bIsFirstPerson;
    ApplyCameraPerspective();
}

void AAfterfallCharacter::ApplyCameraPerspective()
{
    if (!CameraBoom)
    {
        return;
    }

    CameraBoom->TargetArmLength = bIsFirstPerson ? 0.0f : ThirdPersonCameraDistance;
    CameraBoom->SocketOffset = bIsFirstPerson
        ? FVector(0.0f, 0.0f, FirstPersonCameraHeight)
        : FVector(0.0f, 55.0f, 65.0f);

    for (UStaticMeshComponent* Part : PlaceholderBodyParts)
    {
        if (Part)
        {
            Part->SetOwnerNoSee(bIsFirstPerson);
        }
    }
}

void AAfterfallCharacter::MoveForward(const float Value)
{
    if (Controller && FMath::Abs(Value) > KINDA_SMALL_NUMBER)
    {
        const FRotator YawRotation(0.0f, Controller->GetControlRotation().Yaw, 0.0f);
        AddMovementInput(FRotationMatrix(YawRotation).GetUnitAxis(EAxis::X), Value);
    }
}

void AAfterfallCharacter::MoveRight(const float Value)
{
    if (Controller && FMath::Abs(Value) > KINDA_SMALL_NUMBER)
    {
        const FRotator YawRotation(0.0f, Controller->GetControlRotation().Yaw, 0.0f);
        AddMovementInput(FRotationMatrix(YawRotation).GetUnitAxis(EAxis::Y), Value);
    }
}

void AAfterfallCharacter::Turn(const float Value)
{
    AddControllerYawInput(Value);
}

void AAfterfallCharacter::LookUp(const float Value)
{
    AddControllerPitchInput(Value);
}

void AAfterfallCharacter::HandleJumpPressed()
{
    Jump();
}

void AAfterfallCharacter::HandleJumpReleased()
{
    StopJumping();
}

void AAfterfallCharacter::StartSprinting()
{
    if (UCharacterMovementComponent* Movement = GetCharacterMovement())
    {
        Movement->MaxWalkSpeed = SprintSpeed;
    }
}

void AAfterfallCharacter::StopSprinting()
{
    if (UCharacterMovementComponent* Movement = GetCharacterMovement())
    {
        Movement->MaxWalkSpeed = WalkSpeed;
    }
}
