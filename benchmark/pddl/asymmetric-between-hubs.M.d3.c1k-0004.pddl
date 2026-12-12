(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 plane5 plane6 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 57)
         (= (citythreat city2) 759)
         (= (citythreat city3) 602)
         (= (citythreat city4) 980)
         (= (citythreat city5) 486)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 1224)
         (route city0 city1)
         (= (timeTerre city1 city0) 1224)
         (route city1 city0)
         (= (timeTerre city6 city1) 1959)
         (route city6 city1)
         (= (timeTerre city1 city6) 1959)
         (route city1 city6)
         (= (timeTerre city1 city2) 1379)
         (route city1 city2)
         (= (timeTerre city1 city3) 1387)
         (route city1 city3)
         (= (timeTerre city1 city4) 1638)
         (route city1 city4)
         (= (timeTerre city1 city5) 1094)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 1039)
         (route city0 city2)
         (= (timeTerre city2 city0) 1039)
         (route city2 city0)
         (= (timeTerre city6 city2) 2459)
         (route city6 city2)
         (= (timeTerre city2 city6) 2459)
         (route city2 city6)
         (= (timeTerre city2 city1) 1379)
         (route city2 city1)
         (= (timeTerre city2 city3) 1149)
         (route city2 city3)
         (= (timeTerre city2 city4) 1029)
         (route city2 city4)
         (= (timeTerre city2 city5) 393)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 1938)
         (route city0 city3)
         (= (timeTerre city3 city0) 1938)
         (route city3 city0)
         (= (timeTerre city6 city3) 1366)
         (route city6 city3)
         (= (timeTerre city3 city6) 1366)
         (route city3 city6)
         (= (timeTerre city3 city1) 1387)
         (route city3 city1)
         (= (timeTerre city3 city2) 1149)
         (route city3 city2)
         (= (timeTerre city3 city4) 371)
         (route city3 city4)
         (= (timeTerre city3 city5) 824)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 1963)
         (route city0 city4)
         (= (timeTerre city4 city0) 1963)
         (route city4 city0)
         (= (timeTerre city6 city4) 1674)
         (route city6 city4)
         (= (timeTerre city4 city6) 1674)
         (route city4 city6)
         (= (timeTerre city4 city1) 1638)
         (route city4 city1)
         (= (timeTerre city4 city2) 1029)
         (route city4 city2)
         (= (timeTerre city4 city3) 371)
         (route city4 city3)
         (= (timeTerre city4 city5) 813)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 1151)
         (route city0 city5)
         (= (timeTerre city5 city0) 1151)
         (route city5 city0)
         (= (timeTerre city6 city5) 2082)
         (route city6 city5)
         (= (timeTerre city5 city6) 2082)
         (route city5 city6)
         (= (timeTerre city5 city1) 1094)
         (route city5 city1)
         (= (timeTerre city5 city2) 393)
         (route city5 city2)
         (= (timeTerre city5 city3) 824)
         (route city5 city3)
         (= (timeTerre city5 city4) 813)
         (route city5 city4)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (at plane4 city0)
         (at plane5 city0)
         (at plane6 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         (libre plane4)
         (libre plane5)
         (libre plane6)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         (at person7 city0)
         (at person8 city0)
         
)
(:goal (and 
         (at person1 city6)
         (at person2 city6)
         (at person3 city6)
         (at person4 city6)
         (at person5 city6)
         (at person6 city6)
         (at person7 city6)
         (at person8 city6)
         (at plane1 city6)
         (at plane2 city6)
         (at plane3 city6)
         (at plane4 city6)
         (at plane5 city6)
         (at plane6 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 1224 1039 1938 1963 1151 
; Durations (C_G side) : 
; 1959 2459 1366 1674 2082 
; Costs : 
; 57 759 602 980 486 
; Central flights : 
; 0 1379 1387 1638 1094 
; 1379 0 1149 1029 393 
; 1387 1149 0 371 824 
; 1638 1029 371 0 813 
; 1094 393 824 813 0 