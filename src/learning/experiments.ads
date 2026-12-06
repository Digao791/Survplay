package Experiments is

   type Results is record
      Wins : Natural := 0;
      Total_End_Day : Natural := 0;
      Total_Reward : Long_Long_Integer := 0;
   end record;

   function Evaluate_Random (Episodes : Positive; Seed : Integer) return Results;

end Experiments;