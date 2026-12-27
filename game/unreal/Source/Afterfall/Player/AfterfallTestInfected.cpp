#include "AfterfallTestInfected.h"

#include "Components/CapsuleComponent.h"
#include "Components/StaticMeshComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "Kismet/GameplayStatics.h"
#include "UObject/ConstructorHelpers.h"

AAfterfallTestInfected::AAfterfallTestInfected()
{
    PrimaryActorTick.bCanEverTick = true;
    GetCapsuleComponent()->InitCapsuleSize(38.0f, 88.0f);
    GetCharacterMovement()->MaxWalkSpeed = ChaseSpeed;
    GetCharacterMovement()->bOrientRotationToMovement = true;
    GetCharacterMovement()->RotationRate = FRotator(0.0f, 360.0f, 0.0f);
    bUseControllerRotationYaw = false;

    ConstructorHelpers::FObjectFinder<UStaticMesh> CubeMesh(TEXT("/Engine/BasicShapes/Cube.Cube"));
    ConstructorHelpers::FObjectFinder<UStaticMesh> SphereMesh(TEXT("/Engine/BasicShapes/Sphere.Sphere"));

    if (CubeMesh.Succeeded())
    {
        Torso = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("InfectedTorso"));
        Torso->SetupAttachment(RootComponent);
        Torso->SetStaticMesh(CubeMesh.Object);
        Torso->SetRelativeLocation(FVector(0.0f, 0.0f, 8.0f));
        Torso->SetRelativeScale3D(FVector(0.38f, 0.27f, 0.48f));
        Torso->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    }

    if (SphereMesh.Succeeded())
    {
        Head = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("InfectedHead"));
        Head->SetupAttachment(RootComponent);
        Head->SetStaticMesh(SphereMesh.Object);
        Head->SetRelativeLocation(FVector(0.0f, 0.0f, 58.0f));
        Head->SetRelativeScale3D(FVector(0.17f, 0.17f, 0.18f));
        Head->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    }
}

void AAfterfallTestInfected::Tick(const float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);

    ACharacter* Target = UGameplayStatics::GetPlayerCharacter(this, 0);
    if (!Target || Target == this)
    {
        return;
    }

    FVector ToTarget = Target->GetActorLocation() - GetActorLocation();
    ToTarget.Z = 0.0f;
    const float Distance = ToTarget.Size();

    if (Distance > 145.0f)
    {
        AddMovementInput(ToTarget.GetSafeNormal(), 1.0f);
    }
    else if (GetWorld())
    {
        const float Now = GetWorld()->GetTimeSeconds();
        if (Now - LastAttackTime >= AttackCooldown)
        {
            LastAttackTime = Now;
            UGameplayStatics::ApplyDamage(Target, AttackDamage, GetController(), this, UDamageType::StaticClass());
        }
    }
}
