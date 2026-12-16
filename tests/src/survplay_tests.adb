-- Runs the Survplay AUnit suite and propagates failures as a nonzero exit status.
with Ada.Command_Line;
with AUnit;
with AUnit.Reporter.Text;
with AUnit.Run;
with Survplay_Suite;
with Game_Config;
with Grid;

procedure Survplay_Tests is
   function Run is new AUnit.Run.Test_Runner_With_Status
     (Survplay_Suite.Suite);

   Reporter : AUnit.Reporter.Text.Text_Reporter;
   use type AUnit.Status;
begin
   -- The tests check tiles of the fixed layout, whatever Map_Mode the game uses
   Grid.Load (Game_Config.Layout);
   if Run (Reporter) = AUnit.Success then
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Success);
   else
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Survplay_Tests;
