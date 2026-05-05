import codecs
import re

file_path = r"C:\Users\dawnv\test\freeze_scheduler\documents\project report\latex.txt"
out_path = r"C:\Users\dawnv\test\freeze_scheduler\documents\project report\Freeze_Scheduler_Report.tex"

with codecs.open(file_path, 'r', 'utf-8') as f:
    text = f.read()

# Replace core identifying elements
text = text.replace("MOBILE APPLICATION FREEZE AND ALERT SYSTEM", "FREEZE SCHEDULER")
text = text.replace("MILENA-Palliative Health Care", "Freeze Scheduler")
text = text.replace("MOBILE APPLICATION FREEZE AND ALERT", "FREEZE SCHEDULER:")

# Fix the abstract
start_abs = text.find('\\textsc{\\Large\\bfseries ABSTRACT}\\\\')
end_abs = text.find('\\end{center}', start_abs)

if start_abs != -1 and end_abs != -1:
    new_abstract = r"""\textsc{\Large\bfseries ABSTRACT}\\
[1cm]
\justify \fontsize{12}{24} \selectfont {This paper presents Freeze Scheduler, a robust system designed to manage digital distractions and improve user productivity. The application utilizes modern Android features, such as Accessibility Services and Device Administrator API, to monitor and restrict access to specifically selected distracting applications during focus schedules. The platform supports a multi-user environment, ensuring distinct roles for parents and students with PIN-protected controls. It includes customizable scheduling, robust uninstall protection, dynamic focus modes, and insightful device usage reports. Providing a cohesive ecosystem, Freeze Scheduler empowers users to form better study habits, maintain focus, and manage screen time effectively.}

\justify\fontsize{12}{22} \selectfont {\textbf{Key Words :--} Digital Distraction, Focus System, App Blocking, Student Productivity, Accessibility Service, Device Administrator}\\

"""
    text = text[:start_abs] + new_abstract + text[end_abs:]

# Truncate at Introduction and append custom chapters
intro_idx = text.find("\\chapter{INTRODUCTION}")
if intro_idx != -1:
    header = text[:intro_idx]
else:
    header = text

new_chapters = r"""
\chapter{INTRODUCTION}
\thispagestyle{fancy}
\pagenumbering{arabic}

\large\justify In an increasingly connected world, digital devices have become integral to education, work, and entertainment. However, this constant connectivity also brings significant challenges regarding digital distractions and excessive screen time. Students and professionals alike often find themselves procrastinating or losing hours to social media, games, and other unproductive applications. The lack of effective self-regulation tools leads to reduced productivity, poor time management, and compromised academic or professional performance. 

This project proposes a comprehensive solution to this problem through "Freeze Scheduler," a mobile application designed to enforce focus and discipline. The application allows users to create custom schedules during which distracting applications are frozen or blocked. Through an intuitive interface, users can select the applications they wish to block and set the specific days and times for the restriction to be active. 

Freeze Scheduler is built targeting the Android ecosystem, using Flutter for a seamless cross-platform front-end and integrating deeply with native Android APIs, including Accessibility Services and Device Administrator policies. This ensures that the application blocking mechanism is robust and cannot be easily bypassed by killing the app or navigating away. Furthermore, it incorporates an anti-uninstall mechanism, requiring a secure PIN to revoke device admin privileges or uninstall the app. It supports multi-user roles, providing distinct capabilities for parents (who can monitor and control schedules) and students. Ultimately, Freeze Scheduler bridges the gap between digital utility and focus management, acting as a reliable companion for maintaining productivity.

\section{Problem Definition}

\large\justify The proliferation of smartphones and engaging mobile applications has fundamentally altered people's daily routines. A prevailing trend among individuals, particularly students, is the susceptibility to digital distractions. Notifications, social media feeds, and instant gratification loops designed by modern apps frequently interrupt continuous study or deep work sessions. This fragmented attention span poses a complicated challenge regarding time management and educational success. 

As digital learning becomes more prominent, simply taking the device away is no longer a viable solution since smartphones are often required for academic research, communication, or accessing educational materials. The existing built-in solutions often provide easily bypassable restrictions. Without a rigorous, fail-safe mechanism to actively prevent access to distracting applications, individuals struggle to build the discipline necessary to limit their usage. Moreover, traditional digital wellbeing apps often lack the robust parental supervision features coupled with uninstallation protection, rendering them ineffective when the individual simply chooses to delete the app.

In light of these challenges, there is a compelling need to develop an innovative tool that enforces a balanced digital diet. By directly addressing the shortcomings of current systems with sturdy native restrictions, Freeze Scheduler ensures that focus commitments are honored.

\section{Objective}

\large\justify The core objective of the Freeze Scheduler application is to enhance user productivity and focus by restricting access to distracting applications during predetermined timeframes. The primary goal is comprehensive distraction management. 

Firstly, the system facilitates dynamic rule enforcement. By utilizing Android's Accessibility Services, the app detects when a blocked application is launched and seamlessly redirects the user to the home screen, providing an alert that the app is currently restricted. 

Secondly, it promotes schedule-based discipline. The software includes tools for creating, updating, and toggling recurring schedules. Users can define specific time windows (e.g., study hours) and map them to chosen applications that should be locked during that time. 

The system also provides sophisticated multi-user authentication. It distinguishes between a parent and a student, offering different privileges. Parents can securely configure the schedules and monitor device usage, while students are held accountable to the active rules. Secure PIN structures ensure that only authorized users can modify the running schedules or attempt to uninstall the application. 

Overall, the goal of Freeze Scheduler is to improve time management, assist students in adhering to their study schedules, and facilitate the delivery of a distraction-free digital environment.

\section{Scope}
\large\justify The scope of the project extends to delivering a fully functional Android application that seamlessly handles app interception, data persistence, and security. It offers extensive possibilities for educational environments, parental controls, and independent productivity management.

A significant area of focus is the robust integration with the Android OS to retrieve active application states and enforce blockings without draining device resources. It utilizes foreground services and the Device Policy Manager to create a hardened environment. 

Another avenue is the comprehensive statistical reporting of device usage. The application logs background attempts to open blocked apps and monitors the overall foreground usage time of various applications, enabling users or parents to review behavioral patterns. The scope also entails the implementation of local data storage using Shared Preferences to securely manage user configurations, schedules, and cryptographic PIN verifications without relying solely on cloud infrastructure, ensuring privacy and offline capability.

\chapter{EXISTING SYSTEMS}
\thispagestyle{fancy}
\large\justify Over the years, several solutions have been proposed and developed to tackle digital distraction. These systems range from built-in OS features to third-party applications focused on enhancing focus. Below are some of the popular existing systems in the market and their respective features and limitations.

\section{Digital Wellbeing (Google)}
\large\justify Digital Wellbeing is Google's built-in Android suite of tools aimed at helping users manage their device usage. It provides a dashboard to see app usage statistics.
\subsection{Advantages}
Deep Integration natively into the OS. Simple Interface. Automated rules.
\subsection{Limitations}
Easy to Bypass: Users can effortlessly disable Focus Mode or extend app timers with a single tap, lacking a strict enforcement mechanism. Limited Parental Control robustly tied to the device.

\section{Freedom App}
\large\justify Freedom is a cross-platform application and software designed to block distracting websites and apps. It is popular among professionals and students for its ability to sync blocklists across multiple devices.
\subsection{Advantages}
Cross-Platform Sync and Locked Mode offering a strict timer.
\subsection{Limitations}
Subscription Based requiring payment, and Android Platform Restrictions resulting in reliance exclusively on VPN mechanisms for blocking websites, which can interfere with network connectivity.

\section{AppBlock}
\large\justify AppBlock is a dedicated Android application targeted at blocking distracting apps and websites based on specific times, locations, or usage limits.
\subsection{Advantages}
Location and Wi-Fi Triggers allowing situational schedules, and Strict Mode requiring complex overrides.
\subsection{Limitations}
High Battery Consumption due to continuous location tracking, and lacks multi-user segregation like a dedicated Parent/Student dynamic.


\chapter{REQUIREMENT ANALYSIS}
\thispagestyle{fancy}
\section{Product Perspective}
\large\justify The product perspective for Freeze Scheduler revolves around operating as an independent, secure, and robust mobile application that overrides normal app accessibility to regulate digital usage. The application operates primarily on the device locally utilizing Flutter for the UI mapping and communicating continuously with backend Kotlin services. The backend Kotlin services implement Android Accessibility interfaces and Device Policy Manager to maintain an unbreakable freeze schedule.

\section{Product Functions}
\large\justify The system provides dedicated functions for multi-user authentication, rigorous schedule enforcement, and uninstallation protection.
\subsection{General/Authentication Functions}
\begin{itemize}
\item Multi-role Authentication (Parent vs. Student) utilizing distinct PINs.
\item Hardened device administrator activation to forbid application removal.
\end{itemize}
\subsection{Schedule Management Functions}
\begin{itemize}
\item Create, update, toggle, and delete focus schedules dynamically mapping multiple apps.
\end{itemize}
\subsection{Background Enforcement Functions}
\begin{itemize}
\item Accessibility Service polling to detect foreground transitions of blocked apps and intercepting smoothly.
\end{itemize}

\section{User Classes and Characteristics}
\begin{itemize}
\item \textbf{Parent/Guardian:} Administrative capability within the application. Can alter schedules, change PINs, and review usage statistics.
\item \textbf{Student/Target User:} Subjected to the schedules created. Receives alerts and cannot bypass the blocks or uninstall the app.
\end{itemize}

\section{Hardware and Software Requirements}
\subsection{Hardware Requirements}
\large\justify The system requires an Android-powered mobile device (Smartphone or Tablet) holding a minimum of 2GB RAM.
\subsection{Software Requirements}
\large\justify The software is built leveraging the Flutter SDK mapped to the UI using Dart. The core logic surrounding Accessibility and Security uses native Kotlin for Android API level 26 to 34. Local state persistence uses shared\_preferences. Requires Accessibility Access and Device Admin Privileges.

\chapter{SYSTEM DESIGN}
\thispagestyle{fancy}
\section{Design Overview}
\subsection{Design Approach}
\large\justify The application architecture is designed around a reactive component model using Provider for state management in Flutter. The Dart Provider marshals the schedule into JSON, persists it to local storage, and invokes a MethodChannel command. The native service then acts independently via Android Accessibility Service.
\subsection{System Architecture}
\large\justify The system is categorized into three tiers: UI Presentation Tier, Business Logic Tier (Providers), and Native Capability Tier.

\section{Module Design}
\subsection{Module Description}
\begin{itemize}
\item \textbf{Authentication Module:} Handles verification of PIN inputs against locally hashed configurations.
\item \textbf{Schedule Engine:} Responsible for evaluating chronological constraints continuously. 
\item \textbf{Blocker Service:} An omnipresent Android Accessibility Service utilizing TYPE\_WINDOW\_STATE\_CHANGED event hooks.
\item \textbf{Security Manifest Module:} Overrides the native application uninstallation screen demanding a PIN.
\end{itemize}
\subsection{Module Interaction}
\large\justify The user interacts with the UI. Modifying a schedule publishes an update over the MethodChannel. The Blocker Service processes this manifest, caching the new blocked list for low-latency retrieval during application hook intersections.

\section{UML Diagrams}
\subsection{Use Case Diagram}
\begin{center}
    \textbf{[ Use Case Diagram ]}
    \captionof{figure}{Use case diagram}
\end{center}

\subsection{Class Diagram}
\begin{center}
    \textbf{[ Class Diagram ]}
    \captionof{figure}{Class diagram connecting Dart and Native configurations}
\end{center}

\subsection{Activity Diagram}
\begin{center}
    \textbf{[ Activity Diagram ]}
    \captionof{figure}{Activity Diagram portraying background interception}
\end{center}

\section{Dataflow diagram}
\begin{center}
    \textbf{[ Dataflow Diagram ]}
    \captionof{figure}{Dataflow diagram representing communication state}
\end{center}

\section{Database Design}
\subsection{Database Schema}
\large\justify Freeze Scheduler utilizes key-value pair JSON persistence for rapid memory delivery.
\begin{table}[!ht]
\centering
\begin{tabular}{|l|l|}
\hline
\textbf{Data Object} & \textbf{Description} \\ \hline
FreezeSchedule       & ID, Name, BlockedPackages, Start/End Times, Days of Week, isEnabled \\ \hline
System State         & FlutterSharedPreferences values storing uninstall\_pin, parent\_pin, etc. \\ \hline
\end{tabular}
\caption{Local JSON Storage Mapping}
\end{table}
\subsection{ER Diagram}
\begin{center}
    \textbf{[ ER Diagram ]}
    \captionof{figure}{Entity Relationship configuration}
\end{center}

\section{Interface Design}
\subsection{User Interface Design}
\large\justify Designed aligning with Material 3 standard implementations, utilizing clean typography, rounded cards, and adaptive themes optimized for Dark Mode visibility. 
\subsection{Input And Output Design}
\large\justify All user input forms encapsulate rigorous validation. Output includes real-time stat-card updates illustrating precise integers of currently locked packages.

\chapter{PROJECT PLANNING}
\thispagestyle{fancy}
\section{Gantt Chart}
\begin{figure}[!h]
\begin{center}
    \textbf{[ Gantt Chart Illustration ]}
\end{center}
\caption{Project Execution Timeline}
\end{figure}

\chapter{IMPLEMENTATION \& TESTING}
\thispagestyle{fancy}
\section{Implementation}
\large\justify Freeze Scheduler's code integration marries cross-platform Flutter mechanisms with direct native hooks to establish a highly secured perimeter.

\subsection{Core Services Implementation}
\large\justify The core `AppBlockService` extends Android's `AccessibilityService`. Upon startup, the service establishes listeners hooking into `AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED`. The architecture filters events immediately identifying target package names in the blocked array JSON. If identified, it uses `performGlobalAction(GLOBAL_ACTION_HOME)` to suppress rendering.
Moreover, the service evaluates if the current window correlates to settings specifically navigating to Device Administrators. In scenarios where unauthorized uninstall attempts are detected, the system launches `PinGateActivity`, requiring the primary or secondary PIN to proceed with removal.

\subsection{State Management Implementation}
\large\justify Internally, the `ScheduleProvider` polls the system clock constantly against all active schedules holding the predicate `isEnabled == true` evaluating temporal collisions. When a schedule shifts to active, it executes an OS alert tone playback using Dart and synchronously instructs the Kotlin Service to block operations.

\section{Testing}
\large\justify Rigorous software testing ensured stability specifically aimed at evading potential loopholes and battery retention constraints across disparate devices. 

\subsection{Testing Strategies Employed}
\begin{itemize}
\item \textbf{Unit Testing:} Verification of temporal JSON mapping, ensuring time conditions parsed accurately.
\item \textbf{Integration Testing:} Validation of Dart to Kotlin bidirectional Method Channels.
\end{itemize}

\subsection{Test Cases}
\begin{enumerate}
    \item \textbf{Time Execution Parsing:}
    \begin{itemize}
        \item \textbf{Input:} Schedule spanning 22:00 to 06:00 initialized at 01:00 AM.
        \item \textbf{Expected Output:} Provider accurately identifies temporal intersection, establishing active locking correctly.
    \end{itemize}
    \item \textbf{Accessibility Overriding:}
    \begin{itemize}
        \item \textbf{Input:} User launches blocked application natively.
        \item \textbf{Expected Output:} Native Accessibility Service immediately halts execution rendering.
    \end{itemize}
    \item \textbf{Uninstallation Gate Trigger:}
    \begin{itemize}
        \item \textbf{Input:} Student user navigates to Android Settings to remove device admin.
        \item \textbf{Expected Output:} Intercepts and limits removal securely behind PinGateActivity.
    \end{itemize}
\end{enumerate}

\section{Screenshots}
\begin{figure}[htp]
    \centering
    \textbf{[ Dashboard View ]}
    \caption{Interactive Analytical Dashboard}
\end{figure}

\chapter{CONCLUSION AND FUTURE SCOPE}
\thispagestyle{fancy}
\section{Conclusion}
\large\justify The development and implementation of the Freeze Scheduler successfully addresses the rampant issue of digital distractions. By designing a system that deeply integrates with the Android Accessibility framework, it actively intercepts and enforces strict execution policies. The multi-tiered user authentication provides robust utility for parental administration alongside individual accountability for students. The successful execution of anti-uninstall loops mapped directly toward custom PIN verification cements the application as a highly resilient ecosystem.

\section{Future Scope}
\large\justify Future integration of Machine Learning techniques to dynamically map and identify potentially distracting applications based entirely on metadata signatures would significantly fortify automated restrictions. The implementation of cloud synchronization using Firebase would permit cross-device continuity bridging configurations automatically from phone to tablet. 

\newpage
\addcontentsline{toc}{chapter}{References}
\begin{thebibliography}{10}
\sloppy
\item{Android Open Source Project. Accessibility Service Documentation. https://developer.android.com/reference/android/accessibilityservice/}
\sloppy
\item{Flutter SDK Documentation. https://flutter.dev/docs}
\sloppy
\item{Android Enterprise. Device Policy Manager API Guidelines. https://developer.android.com/work/dpc/}
\sloppy
\item{Google Digital Wellbeing Standards. https://wellbeing.google/}
\end{thebibliography}

\newpage
\begin{appendices}
\chapter{Implementation Core Portion}
\section{Kotlin AppBlockService (Background Accessibility Enforcement)}
\begin{verbatim}
package com.example.freeze_scheduler
import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.view.accessibility.AccessibilityEvent

class AppBlockService : AccessibilityService() {

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        val packageName = event.packageName?.toString() ?: return
        if (packageName == "com.example.freeze_scheduler") return

        val uninstallPin = getUninstallPin()
        if (uninstallPin.isNotEmpty()) {
            val isSettings = SETTINGS_PACKAGES.contains(packageName)
            if (isSettings && event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
                // PinGateActivity activation to restrict Deactivation Intent
                launchPinGate(PinGateActivity.MODE_DEACTIVATE_ADMIN)
                return
            }
        }

        if (!isFocusModeOn()) return
        val blockedPackages = getBlockedPackages()
        if (blockedPackages.contains(packageName)) {
            performGlobalAction(GLOBAL_ACTION_HOME)
            showToast("Focus Mode blocked this app")
            showBlockNotification(packageName)
        }
    }
}
\end{verbatim}

\section{Dart Schedule Execution Engine}
\begin{verbatim}
import 'package:flutter/material.dart';

class FreezeSchedule {
  String id;
  String name;
  List<String> blockedPackages;
  int startHour;
  int startMinute;
  int endHour;
  int endMinute;
  List<int> daysOfWeek;
  bool isEnabled;

  bool isActiveNow() {
    final now = DateTime.now();
    final currentDay = now.weekday;
    if (!daysOfWeek.contains(currentDay)) return false;
    if (!isEnabled) return false;

    final nowMinutes = now.hour * 60 + now.minute;
    final startMinutes = startHour * 60 + startMinute;
    final endMinutes = endHour * 60 + endMinute;

    if (startMinutes <= endMinutes) {
      return nowMinutes >= startMinutes && nowMinutes < endMinutes;
    } else {
      return nowMinutes >= startMinutes || nowMinutes < endMinutes;
    }
  }
}
\end{verbatim}
\newpage
\end{appendices}
\end{document}
"""

with codecs.open(out_path, "w", "utf-8") as out:
    out.write(header + new_chapters)
print("LaTeX file securely generated.")
