with Experience;
with Grid;
with Survival;

package body Q_Learning is
   Hunger_Level_Count : constant Positive := 5;
   Learning_Rate      : constant Float := 0.1;
   Discount           : constant Float := 0.99;

   function State_Key (State : Experience.Observation) return Natural is
      Row_Count : constant Positive :=
        Grid.Row_Index'Last - Grid.Row_Index'First + 1;
      Column_Count : constant Positive :=
        Grid.Column_Index'Last - Grid.Column_Index'First + 1;
      Hunger_Band : constant Natural :=
        State.Hunger * Hunger_Level_Count / Survival.Fatal_Hunger;
      Key : Natural := State.Day - 1;
   begin
      Key := Key * Hunger_Level_Count + Hunger_Band;
      Key := Key * (Survival.Initial_Food + 1) + State.Food;
      Key := Key * Row_Count + (State.Location.Row - Grid.Row_Index'First);
      Key := Key * Column_Count
        + (State.Location.Column - Grid.Column_Index'First);

      return Key * 2 + Boolean'Pos (State.Food_Available);
   end State_Key;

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

   function Best_Action
     (Table : Q_Table;
      State : Experience.Observation) return Survival.Action
   is
     (Best (Values_At (Table, State_Key (State))));

   procedure Update
     (Table : in out Q_Table;
      Turn  : Experience.Transition)
   is
      Key    : constant Natural := State_Key (Turn.Before);
      Values : Action_Values := Values_At (Table, Key);
      Target : Float := Float (Turn.Reward);
   begin
      if Turn.Outcome in Survival.Running then
         declare
            Next_Values : constant Action_Values :=
              Values_At (Table, State_Key (Turn.After));
         begin
            Target := Target + Discount * Next_Values (Best (Next_Values));
         end;
      end if;

      Values (Turn.Choice) := Values (Turn.Choice)
        + Learning_Rate * (Target - Values (Turn.Choice));

      Table.Scores.Include (Key, Values);
   end Update;
end Q_Learning;