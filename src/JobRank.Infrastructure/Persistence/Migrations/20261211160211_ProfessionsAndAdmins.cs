using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace JobRank.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class ProfessionsAndAdmins : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            // Eski sorular hiçbir mesleğe ait değil. Sorular ve onlara bağlı maç, puan kayıtları bilerek silinir; hesaplar kalır.
            migrationBuilder.Sql("""
                DELETE FROM [MatchQuestions];
                DELETE FROM [MatchSessions];
                DELETE FROM [WeeklyLeaderboards];
                DELETE FROM [WeeklyChampions];
                DELETE FROM [Questions];
                """);

            migrationBuilder.DropIndex(
                name: "IX_WeeklyLeaderboards_Ranking",
                table: "WeeklyLeaderboards");

            migrationBuilder.DropIndex(
                name: "IX_WeeklyChampions_WeekStartDate",
                table: "WeeklyChampions");

            migrationBuilder.DropIndex(
                name: "IX_Questions_IsActive_Difficulty_Category",
                table: "Questions");

            migrationBuilder.DropCheckConstraint(
                name: "CK_Questions_Category",
                table: "Questions");

            migrationBuilder.RenameColumn(
                name: "Category",
                table: "Questions",
                newName: "ProfessionId");

            migrationBuilder.AddColumn<int>(
                name: "ProfessionId",
                table: "WeeklyLeaderboards",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AddColumn<int>(
                name: "ProfessionId",
                table: "WeeklyChampions",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AddColumn<int>(
                name: "ProfessionId",
                table: "Users",
                type: "int",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "Role",
                table: "Users",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AddColumn<string>(
                name: "Topic",
                table: "Questions",
                type: "nvarchar(60)",
                maxLength: 60,
                nullable: false,
                defaultValue: "");

            migrationBuilder.CreateTable(
                name: "Professions",
                columns: table => new
                {
                    Id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    Name = table.Column<string>(type: "nvarchar(60)", maxLength: 60, nullable: false),
                    LeaderTitle = table.Column<string>(type: "nvarchar(80)", maxLength: 80, nullable: false),
                    IsActive = table.Column<bool>(type: "bit", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Professions", x => x.Id);
                });

            migrationBuilder.CreateIndex(
                name: "IX_WeeklyLeaderboards_ProfessionId",
                table: "WeeklyLeaderboards",
                column: "ProfessionId");

            migrationBuilder.CreateIndex(
                name: "IX_WeeklyLeaderboards_Ranking",
                table: "WeeklyLeaderboards",
                columns: new[] { "WeekStartDate", "ProfessionId", "WeeklyScore", "ScoreReachedAtUtc", "Id" },
                descending: new[] { false, false, true, false, false });

            migrationBuilder.CreateIndex(
                name: "IX_WeeklyChampions_ProfessionId",
                table: "WeeklyChampions",
                column: "ProfessionId");

            migrationBuilder.CreateIndex(
                name: "IX_WeeklyChampions_WeekStartDate_ProfessionId",
                table: "WeeklyChampions",
                columns: new[] { "WeekStartDate", "ProfessionId" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_Users_ProfessionId",
                table: "Users",
                column: "ProfessionId");

            migrationBuilder.CreateIndex(
                name: "IX_Questions_ProfessionId_IsActive_Difficulty",
                table: "Questions",
                columns: new[] { "ProfessionId", "IsActive", "Difficulty" });

            migrationBuilder.CreateIndex(
                name: "IX_Professions_Name",
                table: "Professions",
                column: "Name",
                unique: true);

            migrationBuilder.AddForeignKey(
                name: "FK_Questions_Professions_ProfessionId",
                table: "Questions",
                column: "ProfessionId",
                principalTable: "Professions",
                principalColumn: "Id",
                onDelete: ReferentialAction.Restrict);

            migrationBuilder.AddForeignKey(
                name: "FK_Users_Professions_ProfessionId",
                table: "Users",
                column: "ProfessionId",
                principalTable: "Professions",
                principalColumn: "Id",
                onDelete: ReferentialAction.Restrict);

            migrationBuilder.AddForeignKey(
                name: "FK_WeeklyChampions_Professions_ProfessionId",
                table: "WeeklyChampions",
                column: "ProfessionId",
                principalTable: "Professions",
                principalColumn: "Id",
                onDelete: ReferentialAction.Restrict);

            migrationBuilder.AddForeignKey(
                name: "FK_WeeklyLeaderboards_Professions_ProfessionId",
                table: "WeeklyLeaderboards",
                column: "ProfessionId",
                principalTable: "Professions",
                principalColumn: "Id",
                onDelete: ReferentialAction.Restrict);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            // Meslek bilgisi eski şemaya sığmaz; aynı kayıtlar geri alırken de silinir.
            migrationBuilder.Sql("""
                DELETE FROM [MatchQuestions];
                DELETE FROM [MatchSessions];
                DELETE FROM [WeeklyLeaderboards];
                DELETE FROM [WeeklyChampions];
                DELETE FROM [Questions];
                """);

            migrationBuilder.DropForeignKey(
                name: "FK_Questions_Professions_ProfessionId",
                table: "Questions");

            migrationBuilder.DropForeignKey(
                name: "FK_Users_Professions_ProfessionId",
                table: "Users");

            migrationBuilder.DropForeignKey(
                name: "FK_WeeklyChampions_Professions_ProfessionId",
                table: "WeeklyChampions");

            migrationBuilder.DropForeignKey(
                name: "FK_WeeklyLeaderboards_Professions_ProfessionId",
                table: "WeeklyLeaderboards");

            migrationBuilder.DropTable(
                name: "Professions");

            migrationBuilder.DropIndex(
                name: "IX_WeeklyLeaderboards_ProfessionId",
                table: "WeeklyLeaderboards");

            migrationBuilder.DropIndex(
                name: "IX_WeeklyLeaderboards_Ranking",
                table: "WeeklyLeaderboards");

            migrationBuilder.DropIndex(
                name: "IX_WeeklyChampions_ProfessionId",
                table: "WeeklyChampions");

            migrationBuilder.DropIndex(
                name: "IX_WeeklyChampions_WeekStartDate_ProfessionId",
                table: "WeeklyChampions");

            migrationBuilder.DropIndex(
                name: "IX_Users_ProfessionId",
                table: "Users");

            migrationBuilder.DropIndex(
                name: "IX_Questions_ProfessionId_IsActive_Difficulty",
                table: "Questions");

            migrationBuilder.DropColumn(
                name: "ProfessionId",
                table: "WeeklyLeaderboards");

            migrationBuilder.DropColumn(
                name: "ProfessionId",
                table: "WeeklyChampions");

            migrationBuilder.DropColumn(
                name: "ProfessionId",
                table: "Users");

            migrationBuilder.DropColumn(
                name: "Role",
                table: "Users");

            migrationBuilder.DropColumn(
                name: "Topic",
                table: "Questions");

            migrationBuilder.RenameColumn(
                name: "ProfessionId",
                table: "Questions",
                newName: "Category");

            migrationBuilder.CreateIndex(
                name: "IX_WeeklyLeaderboards_Ranking",
                table: "WeeklyLeaderboards",
                columns: new[] { "WeekStartDate", "WeeklyScore", "ScoreReachedAtUtc", "Id" },
                descending: new[] { false, true, false, false });

            migrationBuilder.CreateIndex(
                name: "IX_WeeklyChampions_WeekStartDate",
                table: "WeeklyChampions",
                column: "WeekStartDate",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_Questions_IsActive_Difficulty_Category",
                table: "Questions",
                columns: new[] { "IsActive", "Difficulty", "Category" });

            migrationBuilder.AddCheckConstraint(
                name: "CK_Questions_Category",
                table: "Questions",
                sql: "[Category] BETWEEN 1 AND 5");
        }
    }
}
