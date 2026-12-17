# يُبنى من جذر المستودع: docker build -f services/sis/Dockerfile .
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY global.json Directory.Build.props Directory.Packages.props .editorconfig ./
COPY src/ src/
COPY services/sis/src/ services/sis/src/
RUN dotnet publish services/sis/src/EduErp.Sis.Api/EduErp.Sis.Api.csproj -c Release -o /app

FROM mcr.microsoft.com/dotnet/aspnet:10.0
WORKDIR /app
COPY --from=build /app .
USER app
ENV ASPNETCORE_HTTP_PORTS=8080
EXPOSE 8080
ENTRYPOINT ["dotnet", "EduErp.Sis.Api.dll"]
