with Ada.Directories;
with Ada.Exceptions;
with Ada.Text_IO;
with Ada.Command_Line;
with Ada.Strings.Fixed;
with Ada.IO_Exceptions;

procedure Music_Library_Beautify is
   use Ada.Directories;
   use Ada.Exceptions;
   use Ada.Text_IO;
   use Ada.Command_Line;
   use Ada.Strings.Fixed;

   --  Custom exception for invalid filenames
   Invalid_Filename_Error : exception;

   --  Constant for the separator
   SEPARATOR : constant String := " - ";

   --  Function to check if filename contains the substring " - "
   function Has_Author_Separator (Filename : String) return Boolean is
   begin
      return Index (Filename, SEPARATOR) > 0;
   end Has_Author_Separator;

   --  Function to extract author name from filename
   --  Assumes format: "Author - Rest of filename"
   function Extract_Author (Filename : String) return String is
      Separator_Pos : constant Natural := Index (Filename, SEPARATOR);
   begin
      if Separator_Pos = 0 then
         raise Invalid_Filename_Error with "Filename does not contain '" &
           SEPARATOR & "' separator";
      end if;

      --  Extract author name (everything before " - ")
      return Filename (Filename'First .. Separator_Pos - 1);
   end Extract_Author;

   --  Procedure to process a single file
   procedure Process_File (Directory, Filename : String) is

      --  Way better than simple Rename, works also on network share.
      procedure Move_File (Source, Target : String) is
      begin
         if Exists (Target) then
            Delete_File (Target);
         end if;
         Copy_File (Source, Target);
         Delete_File (Source);

      exception
         when others =>
            if Exists (Target) then
               Delete_File (Source);
            end if;
            raise;
      end Move_File;

      Author_Name : constant String := Extract_Author (Filename);
      Author_Dir  : constant String := Compose (Directory, Author_Name);
      Source_Path : constant String := Compose (Directory, Filename);
      Dest_Path   : constant String := Compose (Author_Dir, Filename);
   begin
      Put_Line ("Processing: " & Filename);
      Put_Line ("  Author: " & Author_Name);

      --  Check if directory exists, create if not
      if not Exists (Author_Dir) then
         Put_Line ("  Creating directory: " & Author_Name);
         Create_Directory (Author_Dir);
      end if;

      --  Move the file to the author's directory (name unchanged)
      Put_Line ("  Moving to: " & Dest_Path);
      Move_File (Source_Path, Dest_Path);

      Put_Line ("  Done.");
   exception
      when E : Invalid_Filename_Error =>
         Put_Line ("  Error: " & Exception_Message (E));
      when E : Ada.IO_Exceptions.Name_Error =>
         Put_Line ("  Error: Cannot access file - " & Exception_Message (E));
      when E : Ada.IO_Exceptions.Use_Error =>
         Put_Line ("  Error: Cannot create directory or move file - " &
                    Exception_Message (E));
   end Process_File;

   --  Main procedure
   procedure Process_Directory (Directory : String) is
      Search : Search_Type;
      Dir_Entry : Directory_Entry_Type;
      File_Count : Natural := 0;
      Processed_Count : Natural := 0;
   begin
      Put_Line ("Scanning directory: " & Directory);
      Put_Line ("Looking for files with '" & SEPARATOR & "'" &
                " in their names...");
      New_Line;
      --  Start searching for all files in current directory
      Start_Search (Search,
                   Directory => Directory,
                   Pattern => "",
                   Filter => (Ordinary_File => True, others => False));
      --  Process each file
      while More_Entries (Search) loop
         Get_Next_Entry (Search, Dir_Entry);
         declare
            Filename : constant String := Simple_Name (Dir_Entry);
         begin
            File_Count := File_Count + 1;
            if Has_Author_Separator (Filename) then
               Processed_Count := Processed_Count + 1;
               Process_File (Directory, Filename);
               New_Line;
            end if;
         end;
      end loop;

      End_Search (Search);

      --  Summary
      Put_Line ("========================================");
      Put_Line ("Summary:");
      Put_Line ("  Total files scanned: " & Natural'Image (File_Count));
      Put_Line ("  Files processed: " & Natural'Image (Processed_Count));

   exception
      when E : others =>
         Put_Line ("Error during directory scan: " & Exception_Message (E));
   end Process_Directory;

begin
   --  Check command line arguments
   if Argument_Count = 0 then
      Process_Directory (Current_Directory);
   else
      for I in 1 .. Argument_Count loop
         Process_Directory (Directory => Argument (I));
      end loop;
   end if;

exception
   when E : others =>
      Put_Line ("Fatal error: " & Exception_Message (E));
end Music_Library_Beautify;
