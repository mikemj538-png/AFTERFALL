#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "AfterfallGreyboxWorld.generated.h"

class UDirectionalLightComponent;
class UInstancedStaticMeshComponent;
class USkyLightComponent;

UCLASS()
class AFTERFALL_API AAfterfallGreyboxWorld : public AActor
{
    GENERATED_BODY()

public:
    AAfterfallGreyboxWorld();
    virtual void BeginPlay() override;

protected:
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "AFTERFALL|World")
    TObjectPtr<UInstancedStaticMeshComponent> CityGeometry;

    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "AFTERFALL|World")
    TObjectPtr<UDirectionalLightComponent> SunLight;

    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "AFTERFALL|World")
    TObjectPtr<USkyLightComponent> SkyLight;

private:
    void AddBlock(const FVector& Location, const FVector& Scale);
    void BuildTestDistrict();
};
