with Survival; use Survival;
with Ada.Text_IO; use Ada.Text_IO;

package body Player is 

   -- Automatic Action Selection
   function Chose_Action (State : Survival.Game_State) return Action is
   begin
      if Hunger (State) >= 30 and then Food (State) > 0 then
         return Eat;
      else
         return Wait;
      end if;
   end Chose_Action;

   -- Manual Action Selection
   function Read_Action return Action is
      Input : String (1 .. 10);
      Last  : Natural;
   begin
      loop
      Put_Line ("[w] Wait | [e] Eat > ");
      Flush;

      declare
         Input : constant String := Get_Line;
      begin
         if Input = "w" then
            return Wait;
         elsif Input = "e" then
            return Eat;
         end if;
      end;
      end loop;
   end Read_Action;
end Player;