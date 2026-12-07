with Ada.Strings.Fixed;
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Float_Text_IO; 
with Ada.Strings;
with Survival; use Survival;
with Q_Learning;

package body Metrics_Display is 

   function Int (Value : Long_Long_Integer; Width : Positive) return String is 
      (Ada.Strings.Fixed.Tail 
         (Ada.Strings.Fixed.Trim 
            (Long_Long_Integer'Image (Value),
               Ada.Strings.Both), Width));

   function Num 
      (Value : Float; Width : Natural := 0; Decimals : Natural := 1) return String
   is
      Buffer : String (1 .. 24); 
   begin
      Ada.Float_Text_IO.Put (Buffer, Value, Aft => Decimals, Exp => 0);
      declare
         Text : constant String := Ada.Strings.Fixed.Trim (Buffer, Ada.Strings.Both);
      begin
         if width = 0 then
            return Text;
         end if;
      return Ada.Strings.Fixed.Tail (Text, Width);
      end;
   end Num;

   function Pct (Value : Float) return String
   is (Num (Value) & "%");

   procedure Display_Metrics (Metrics : Monitor) is
   begin
      Display_Episodes_Metrics (Metrics);
      Display_Steps_Metrics (Metrics);
      Display_Learning_Metrics (Metrics);
      Display_Evaluation_Metrics (Metrics);
   end Display_Metrics;

   procedure Display_Episodes_Metrics (Metrics : Monitor) is 
   begin
      Put_Line ("========== Episodes Metrics ============");

      Put_Line ("Episodes:" & Training_Metrics.Counter'Image
                  (Training_Metrics.Episodes (Metrics)));
      Put_Line ("Wins:" & Training_Metrics.Counter'Image
                  (Training_Metrics.Wins (Metrics))
                & " | Deaths:" & Training_Metrics.Counter'Image
                  (Training_Metrics.Deaths (Metrics)));
      Put_Line ("Win rate: " & Pct (Training_Metrics.Win_Rate (Metrics)));
      Put_Line ("Average end day: "
                &  Num (Training_Metrics.Average_End_Day (Metrics)));
      Put_Line ("Average reward: "
                & Num (Training_Metrics.Average_Reward (Metrics)));
      Put_Line ("Best reward:"
                & Integer'Image (Training_Metrics.Best_Reward (Metrics)));

      Put_Line ("========================================");
   end Display_Episodes_Metrics;

   procedure Display_Steps_Metrics (Metrics : Monitor) is
   begin
      Put_Line ("========== STEPS METRICS ============");
      Put_Line ("Steps:" & Training_Metrics.Counter'Image
                  (Training_Metrics.Steps (Metrics))
                & " | Average per episode:"
                & Num (Training_Metrics.Average_Steps (Metrics)));
      Put_Line ("Random choices: "
                & Pct (Training_Metrics.Random_Choice_Rate (Metrics)));
      for A in Survival.Action loop
         Put_Line ("  " & Survival.Action'Image (A) & ": "
                   & Pct (Training_Metrics.Action_Share (Metrics, A)));
      end loop;
      Put_Line ("========================================");
   end Display_Steps_Metrics;

   procedure Display_Learning_Metrics (Metrics : Monitor) is
      Possible : constant Float := Float (Q_Learning.Key_Space);
   begin
      if Updates (Metrics) = 0 then
         return;   --  no learning (e.g. the random baseline)
      end if;

      Put_Line ("========== LEARNING METRICS ============");
      Put_Line ("Q-table states:" & Natural'Image (Table_Size (Metrics))
                & " of" & Positive'Image (Q_Learning.Key_Space) & " possible ("
                & Pct (100.0 * Float (Table_Size (Metrics)) / Possible) & ")");
      Put_Line ("Q-table updates:" & Counter'Image (Updates (Metrics)));
      Put_Line ("|TD error| ordinary steps: average "
                & Num (Average_Abs_TD (Metrics), 0, 3)
                & " | max " & Num (Max_Abs_TD (Metrics), 0, 2));
      Put_Line ("|TD error| episode end:     average "
                & Num (Average_Terminal_TD (Metrics), 0, 1));
      Put_Line ("========================================");
   end Display_Learning_Metrics;

   procedure Display_Evaluation_Metrics (Metrics : Monitor) is 
   begin
      if Evaluations (Metrics) = 0 then 
         return; -- random baseline
      end if;

      Put_Line ("========== GREEDY EVALUATIONS ============");
      Put_Line ("Evaluations:" & Counter'Image (Evaluations (Metrics))
                & " | Wins:" & Counter'Image (Evaluation_Wins (Metrics)));
      if First_Evaluation_Win (Metrics) = 0 then
         Put_Line ("First greedy win: none");
      else
         Put_Line ("First greedy win: after episode"
                   & Natural'Image (First_Evaluation_Win (Metrics)));
      end if;
      Put_Line ("==========================================");
   end Display_Evaluation_Metrics;

   function Verdict (E : Evaluation) return String is 
      (case E.Outcome is 
         when Goal_Reached => "WIN",
         when Dead         => "DEAD",
         When Running      => "-");

   procedure Display_Interval_Header is
   begin
      Put_Line ("Episodes      | Wins | Win rate | Avg day | Avg reward"
                              & " | Random |  Wait |  Move |   Eat"
                              & " | States | New/1k | TD avg | End TD"
                              & " | Greedy | G.day | G.reward");
   end Display_Interval_Header;

   procedure Display_Interval (Completed : Positive; Metrics : Monitor) 
   is
      Count : constant Long_Long_Integer := 
         Long_Long_Integer( Episodes (Metrics, Recent));
      First : constant Long_Long_Integer :=
         Long_Long_Integer (Completed) - Count + 1;
      Moves : constant Float := 
         Action_Share (Data => Metrics, Choice => Survival.Move_North, Over => Recent) +
         Action_Share (Data => Metrics, Choice => Survival.Move_South, Over => Recent) +
         Action_Share (Data => Metrics, Choice => Survival.Move_West, Over => Recent) +
         Action_Share (Data => Metrics, Choice => Survival.Move_East, Over => Recent);
      G : constant Evaluation := Last_Evaluation (Metrics);
      Learned : constant Boolean := Updates (Metrics, Recent) > 0;
   begin
      Put_Line
        (Int (First, 5) & " -" & Int (Long_Long_Integer (Completed), 5)
         & " | " & Int (Wins (Metrics, Recent), 4)
         & " | " & Num (Win_Rate (Metrics, Recent), 7) & "%"
         & " | " & Num (Average_End_Day (Metrics, Recent), 7)
         & " | " & Num (Average_Reward (Metrics, Recent), 10)
         & " | " & Num (Random_Choice_Rate (Metrics, Recent), 5) & "%"
         & " | " & Num (Action_Share (Metrics, Wait, Recent), 4) & "%"
         & " | " & Num (Moves, 4) & "%"
         & " | " & Num (Action_Share (Metrics, Eat, Recent), 3) & "%"
                  & " | " & (if Learned then Int (Long_Long_Integer (Table_Size (Metrics)), 6)
                    else Ada.Strings.Fixed.Tail ("-", 6))
         & " | " & (if Learned then Num (New_State_Rate (Metrics, Recent), 6)
                    else Ada.Strings.Fixed.Tail ("-", 6))
         & " | " & (if Learned then Num (Average_Abs_TD (Metrics, Recent), 6, 3)
                    else Ada.Strings.Fixed.Tail ("-", 6))
         & " | " & (if Learned then Num (Average_Terminal_TD (Metrics, Recent), 6)
                    else Ada.Strings.Fixed.Tail ("-", 6))
         & " | " & Ada.Strings.Fixed.Tail (Verdict (G), 6)
         & " | " & (if G.Outcome = Running then Ada.Strings.Fixed.Tail ("-", 5)
                    else Int (Long_Long_Integer (G.End_Day), 5))
         & " | " & (if G.Outcome = Running then Ada.Strings.Fixed.Tail ("-", 8)
                    else Int (Long_Long_Integer (G.Reward), 8)));
   end Display_Interval;
end Metrics_Display;