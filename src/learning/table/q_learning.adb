with Experience;
with Grid;
with Survival;
with Game_Config;

package body Q_Learning is
   Hunger_Level_Count : constant Positive := Game_Config.Hunger_Bands;
   Learning_Rate      : constant Float := Game_Config.Learning_Rate;
   Discount           : constant Float := Game_Config.Discount;

   -- Creates the Key used in Map
   -- It is generated based on current state of the game
   function State_Key (State : Experience.Observation) return Natural is
      Row_Count : constant Positive :=
        Grid.Row_Index'Last - Grid.Row_Index'First + 1;
      Column_Count : constant Positive :=
        Grid.Column_Index'Last - Grid.Column_Index'First + 1;
      Hunger_Band : constant Natural :=
        State.Hunger * Hunger_Level_Count / Survival.Fatal_Hunger;
      Key : Natural := Boolean'Pos (State.Day = Survival.Survival_Goal);
   begin
      Key := Key * Survival.Ticks_Per_Day + State.Tick;
      Key := Key * Hunger_Level_Count + Hunger_Band;
      Key := Key * (Survival.Food_Capacity + 1) + State.Food;
      Key := Key * Row_Count + (State.Location.Row - Grid.Row_Index'First);
      Key := Key * Column_Count
        + (State.Location.Column - Grid.Column_Index'First);

      for Has_Fruit of State.Fruits loop
         Key := Key * 2 + Boolean'Pos (Has_Fruit);
      end loop;

      return Key;

   end State_Key;

   function Key_Space return Positive is 
      (
         2 * Survival.Ticks_Per_Day
         * Hunger_Level_Count
         * (Food_Capacity + 1)
         * (Grid.Row_Index'Last - Grid.Row_Index'First + 1)
         * (Grid.Column_Index'Last - Grid.Column_Index'First + 1)
         * 2 ** Game_Config.Food_Count 
      );

   function Size (Table : Q_Table) return Natural is
      (Natural (Table.Scores.Length));

   -- Returns an array of actions values
   -- If there is no key, we return [0, 0, 0, 0, 0, ...] (Based on number of actions)
   -- Otherwise, it returns the values from the existing key
   function Values_At
     (Table : Q_Table; Key : Natural) return Action_Values
   is
      Cursor : constant State_Values.Cursor := Table.Scores.Find (Key);
   begin
      if State_Values.Has_Element (Cursor) then
         return State_Values.Element (Cursor);
      end if;

      return (others => 0.0);
   end Values_At;

   function Get_Value 
      (Table  : Q_Table;
         State  : Experience.Observation;
         Choice : Survival.Action) return Float
      is
         Values : constant Action_Values := Values_At (Table, State_Key (State));
      begin
         return Values (Choice);
      end Get_Value;

   -- Finds the Best action in returned array from function Values_At
   -- It will run from values in the action array [a1 a2 a3 a4 a5 ...]
   function Best (Values : Action_Values) return Survival.Action is
      Choice : Survival.Action := Survival.Action'First;
   begin
      for Candidate in Survival.Action loop
         if Values (Candidate) > Values (Choice) then
            Choice := Candidate;
         end if;
      end loop;

      return Choice;
   end Best;

   -- Best_Action Calls the Best action based in current state
   function Best_Action
     (Table : Q_Table;
      State : Experience.Observation) return Survival.Action
   is
     (Best (Values_At (Table, State_Key (State))));

   -- Update the Q Table
   -- Q(s, a) <- Q(s,a) + a[R + y*max(Q(s',a)) - Q(s,a)]
   procedure Update
     (Table : in out Q_Table;
      Turn  : Experience.Transition;
      TD_Error : out Float)
   is
      Key    : constant Natural := State_Key (Turn.Before); -- Get Current State Key
      Values : Action_Values := Values_At (Table, Key); -- Get array of actions values for key
      Target : Float := Float (Turn.Reward); -- Get Reward of Action (eg. Day Completed + 1, Dead -100, Win + 100)
   begin
      if Turn.Outcome in Survival.Running then
         declare
            Next_Values : constant Action_Values :=
              Values_At (Table, State_Key (Turn.After)); -- Get Next Turn Key and Values
         begin
            Target := Target + Discount * Next_Values (Best (Next_Values));
         end;
      end if;

      TD_Error := Target - Values (Turn.Choice); 
      Values (Turn.Choice) := Values (Turn.Choice) + Learning_Rate * TD_Error;

      Table.Scores.Include (Key, Values);
   end Update;
end Q_Learning;