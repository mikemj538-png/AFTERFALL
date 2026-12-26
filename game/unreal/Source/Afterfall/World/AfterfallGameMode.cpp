#include "AfterfallGameMode.h"
#include "Player/AfterfallCharacter.h"

AAfterfallGameMode::AAfterfallGameMode()
{
    DefaultPawnClass = AAfterfallCharacter::StaticClass();
}
