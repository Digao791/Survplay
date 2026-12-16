with Experience;
with Experiments;
with Game_Config;
with Live_Feed;
with Survival;
with Training_Metrics;
with Grid;

package body Watch_Mode is

   --------------
   -- Emit_Map --
   --------------

   procedure Emit_Map is
   begin
      Live_Feed.Begin_Map;
      for Row in Grid.Row_Index loop
         Live_Feed.Map_Row (Grid.Row_Image (Row));
      end loop;
      Live_Feed.End_Map;
   end Emit_Map;

   -------------
   -- On_Step --
   -------------

   --  Turn.After: Refers to post action decision
   procedure On_Step (Report : Experiments.Step_Report) is
      After : Experience.Observation renames Report.Turn.After;
   begin
      Live_Feed.Emit_Step
        (Data   =>
           (Episode   => Report.Episode,
            Epsilon   => Report.Epsilon,
            Day       => After.Day,
            Tick      => After.Tick,
            Hunger    => After.Hunger,
            Food      => After.Food,
            Row       => After.Location.Row,
            Col       => After.Location.Column,
            Exploring => Report.Exploring,
            Reward    => Report.Turn.Reward),
         Bushes => Live_Feed.Flag_List (After.Fruits (1 .. Grid.Get_Bushes_Count)),
         Action => Survival.Action'Image (Report.Turn.Choice),
         Status => Survival.Run_Status'Image (Report.Turn.Outcome));
   end On_Step;

   ----------------
   -- On_Episode --
   ----------------

   procedure On_Episode (Report : Experiments.Episode_Report) is
   begin
      Live_Feed.Emit_Episode
        (Episode => Report.Episode,
         Outcome => Survival.Run_Status'Image (Report.Outcome),
         End_Day => Report.End_Day,
         Reward  => Report.Reward);
   end On_Episode;

   ---------
   -- Run --
   ---------

   procedure Run is
      Episodes : constant Positive := Game_Config.Training_Episodes;
      Metrics  : Training_Metrics.Monitor;
      Summary  : Experiments.Results;
      pragma Unreferenced (Summary);
   begin
      Emit_Map;
      Summary := Experiments.Run
        (Episodes   => Episodes,
         Seed       => Game_Config.Seed,
         Mode       => Experiments.Training,
         Metrics    => Metrics,
         On_Episode => On_Episode'Access,
         On_Step    => On_Step'Access);
      Live_Feed.Emit_Done (Episodes);
   end Run;

end Watch_Mode;
