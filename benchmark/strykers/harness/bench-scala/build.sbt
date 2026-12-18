ThisBuild / scalaVersion := "3.9.0"

lazy val logsum = (project in file("."))
  .settings(
    name := "logsum",
    scalacOptions ++= Seq("-deprecation", "-feature", "-Werror"),
    libraryDependencies ++= Seq(
      "com.lihaoyi" %% "ujson" % "4.4.3",
      "org.scalatest" %% "scalatest" % "3.2.20" % Test,
    ),
    coverageExcludedFiles := ".*Types\\.scala",
    coverageMinimumStmtTotal := 100,
    coverageMinimumBranchTotal := 100,
    coverageFailOnMinimum := true,
  )
