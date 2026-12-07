with Survival;
with Training_Metrics;
package Experiments is

   type Experiment_Mode is (Random_Baseline, Training);

   type Evaluation_Result is record
      Outcome  :  Survival.Run_Status := Survival.Running;
      End_Day  :  Positive := 1;
      Reward   :  Integer  := 0;
   end record;

   type Results is record
      Evaluation : Evaluation_Result;
   end record;

   function Run 
      (Episodes : Positive; Seed : Integer; Mode : Experiment_Mode;
         Metrics : in out Training_Metrics.Monitor;
         On_Episode  : access procedure
            (Episode : Positive; Epsilon : Float ; Outcome : Survival.Run_Status;
             End_Day : Positive; Reward : Integer) := null;
         On_Progress : access procedure 
            (Completed : Positive; Metrics : Training_Metrics.Monitor) := null) return Results;

end Experiments;