with Grid;
with Survival; use Survival;
with Ada.Text_IO; use Ada.Text_IO;

package body Player is 

   -- Automatic Action Selection
   function Chose_Action (State : Survival.Game_State) return Action is
   begin
      if Hunger (State) >= Hunger_Relief and then Food (State) > 0 then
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
      Put_Line ("[r] Wait | [e] Eat > ");
      Put_Line ("[d] East | [s] South | [w] North | [a] West ");
      Flush;

      declare
         Input : constant String := Get_Line;
      begin
         if Input = "r" then
            return Wait;
         elsif Input = "e" then
            return Eat;
         elsif Input = "d" then
            return Move_East;
         elsif Input = "s" then
            return Move_South;
         elsif Input = "w" then
            return Move_North;
         elsif Input = "a" then
            return Move_West;
         end if;
      end;
      end loop;
   end Read_Action;
end Player;