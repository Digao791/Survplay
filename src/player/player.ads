with Survival; use Survival;

package Player is
   function Chose_Action (State : Survival.Game_State) return Action;
   function Read_Action return Action;
end Player;