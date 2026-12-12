(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 - aircraft
            person1 person2 person3 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 138)
         (= (citythreat city2) 749)
         (= (citythreat city3) 985)
         (= (citythreat city4) 174)
         (= (citythreat city5) 243)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 1121)
         (route city0 city1)
         (= (timeTerre city1 city0) 1121)
         (route city1 city0)
         (= (timeTerre city6 city1) 1121)
         (route city6 city1)
         (= (timeTerre city1 city6) 1121)
         (route city1 city6)
         (= (timeTerre city1 city2) 926)
         (route city1 city2)
         (= (timeTerre city1 city3) 2260)
         (route city1 city3)
         (= (timeTerre city1 city4) 56)
         (route city1 city4)
         (= (timeTerre city1 city5) 844)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 1085)
         (route city0 city2)
         (= (timeTerre city2 city0) 1085)
         (route city2 city0)
         (= (timeTerre city6 city2) 1085)
         (route city6 city2)
         (= (timeTerre city2 city6) 1085)
         (route city2 city6)
         (= (timeTerre city2 city1) 926)
         (route city2 city1)
         (= (timeTerre city2 city3) 1334)
         (route city2 city3)
         (= (timeTerre city2 city4) 870)
         (route city2 city4)
         (= (timeTerre city2 city5) 82)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 2019)
         (route city0 city3)
         (= (timeTerre city3 city0) 2019)
         (route city3 city0)
         (= (timeTerre city6 city3) 2019)
         (route city6 city3)
         (= (timeTerre city3 city6) 2019)
         (route city3 city6)
         (= (timeTerre city3 city1) 2260)
         (route city3 city1)
         (= (timeTerre city3 city2) 1334)
         (route city3 city2)
         (= (timeTerre city3 city4) 2204)
         (route city3 city4)
         (= (timeTerre city3 city5) 1416)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 1097)
         (route city0 city4)
         (= (timeTerre city4 city0) 1097)
         (route city4 city0)
         (= (timeTerre city6 city4) 1097)
         (route city6 city4)
         (= (timeTerre city4 city6) 1097)
         (route city4 city6)
         (= (timeTerre city4 city1) 56)
         (route city4 city1)
         (= (timeTerre city4 city2) 870)
         (route city4 city2)
         (= (timeTerre city4 city3) 2204)
         (route city4 city3)
         (= (timeTerre city4 city5) 788)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 1056)
         (route city0 city5)
         (= (timeTerre city5 city0) 1056)
         (route city5 city0)
         (= (timeTerre city6 city5) 1056)
         (route city6 city5)
         (= (timeTerre city5 city6) 1056)
         (route city5 city6)
         (= (timeTerre city5 city1) 844)
         (route city5 city1)
         (= (timeTerre city5 city2) 82)
         (route city5 city2)
         (= (timeTerre city5 city3) 1416)
         (route city5 city3)
         (= (timeTerre city5 city4) 788)
         (route city5 city4)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         
)
(:goal (and 
         (at person1 city6)
         (at person2 city6)
         (at person3 city6)
         (at plane1 city6)
         (at plane2 city6)
         (at plane3 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations : 
; 1121 1085 2019 1097 1056 
; Costs : 
; 138 749 985 174 243 
; Central flights : 
; 0 926 2260 56 844 
; 926 0 1334 870 82 
; 2260 1334 0 2204 1416 
; 56 870 2204 0 788 
; 844 82 1416 788 0 